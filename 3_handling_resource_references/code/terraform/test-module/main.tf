

resource "aws_s3_bucket" "module-bucket" {
  bucket = "module-bucket"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "module-encrypt" {
  bucket = aws_s3_bucket.module-bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
    }
  }
}