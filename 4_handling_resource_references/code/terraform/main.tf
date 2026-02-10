terraform { 
  cloud { 
    
    organization = "chrisl" 

    workspaces { 
      name = "Example2" 
    } 
  } 
}


provider "aws" {
    region = "us-east-1"
}

resource "aws_s3_bucket" "mybucket" {
  bucket = "mybucket"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "example" {
  bucket = aws_s3_bucket.mybucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
    }
  }
}



module "test-module" {
  source = "./test-module"
}