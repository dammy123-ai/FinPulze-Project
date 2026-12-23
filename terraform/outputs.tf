output "public_ip" {
  value = aws_eip.ip.public_ip
}
output "bucket" {
  value = aws_s3_bucket.backups.bucket
}
