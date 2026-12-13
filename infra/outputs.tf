output "site_url" {
  description = "画面のURL"
  value       = "https://${aws_cloudfront_distribution.web.domain_name}"
}

output "bucket_name" {
  description = "画面のファイルを置くS3バケット名"
  value       = aws_s3_bucket.web.bucket
}

output "s3_direct_url" {
  description = "S3に直接アクセスするURL（AccessDeniedになることの確認用）"
  value       = "https://${aws_s3_bucket.web.bucket_regional_domain_name}/index.html"
}
