# ============================================================
# 画面（静的ファイル）の配信: S3（非公開） + CloudFront
# ============================================================

# ---------- S3バケット: 画面のファイルの置き場所 ----------
resource "aws_s3_bucket" "web" {
  # バケット名は全世界で一意である必要があるため、末尾をランダムにする
  bucket_prefix = "traveling-info-web-"

  # 学習用のため、中身が入っていても terraform destroy で削除できるようにする
  force_destroy = true
}

# バケットへの「公開」を4つの観点すべてで禁止する
resource "aws_s3_bucket_public_access_block" "web" {
  bucket = aws_s3_bucket.web.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ---------- OAC: CloudFrontだけがS3を読めるようにする仕組み ----------
resource "aws_cloudfront_origin_access_control" "web" {
  name                              = "traveling-info-web-oac"
  description                       = "Allow only CloudFront to read the web bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# ---------- CloudFront: 画面を世界中に配信する入口 ----------
resource "aws_cloudfront_distribution" "web" {
  enabled             = true
  comment             = "traveling-information-app frontend"
  default_root_object = "index.html"
  price_class         = "PriceClass_200" # 日本を含むアジア・北米・欧州の配信拠点を使う

  # オリジン: CloudFrontがファイルを取りに行く元（S3バケット）
  origin {
    origin_id                = "s3-web"
    domain_name              = aws_s3_bucket.web.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.web.id
  }

  # キャッシュの動作: どのリクエストをどう処理するか
  default_cache_behavior {
    target_origin_id       = "s3-web"
    viewer_protocol_policy = "redirect-to-https" # HTTPで来たらHTTPSに転送する
    allowed_methods        = ["GET", "HEAD"]     # 画面の配信なので読み取りだけ
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    # AWSが用意しているキャッシュポリシー「CachingOptimized」
    cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # 独自ドメインは使わず、CloudFront標準の証明書（*.cloudfront.net）を使う
  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

# ---------- バケットポリシー: 「このCloudFrontからの読み取りだけ」を許可 ----------
data "aws_iam_policy_document" "web_bucket" {
  statement {
    sid       = "AllowCloudFrontRead"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.web.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    # 自分のCloudFrontディストリビューションからのアクセスに限定する
    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.web.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "web" {
  bucket = aws_s3_bucket.web.id
  policy = data.aws_iam_policy_document.web_bucket.json

  # 公開禁止の設定を先に作ってから、ポリシーを付ける
  depends_on = [aws_s3_bucket_public_access_block.web]
}

# ---------- 画面のファイルをS3にアップロード ----------
resource "aws_s3_object" "index" {
  bucket       = aws_s3_bucket.web.id
  key          = "index.html"
  source       = "${path.module}/../web/index.html"
  content_type = "text/html; charset=utf-8"

  # ファイルの中身が変わったときだけ、アップロードし直す
  etag = filemd5("${path.module}/../web/index.html")
}
