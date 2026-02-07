# Intentionally vulnerable Terraform for security demos
# DO NOT deploy to production!

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# ============================================
# VULNERABILITY: S3 Bucket - Public Access
# ============================================
resource "aws_s3_bucket" "data_bucket" {
  bucket = "acme-customer-data-prod"

  tags = {
    Name        = "Customer Data"
    Environment = "Production"
  }
}

# ISSUE: Public ACL on sensitive data bucket
resource "aws_s3_bucket_acl" "data_bucket_acl" {
  bucket = aws_s3_bucket.data_bucket.id
  acl    = "public-read"  # VULNERABILITY: Public access to customer data!
}

# ISSUE: No encryption at rest
resource "aws_s3_bucket_versioning" "data_bucket_versioning" {
  bucket = aws_s3_bucket.data_bucket.id
  versioning_configuration {
    status = "Disabled"  # VULNERABILITY: No versioning for data protection
  }
}

# ============================================
# VULNERABILITY: Security Group - Open Ingress
# ============================================
resource "aws_security_group" "app_sg" {
  name        = "app-security-group"
  description = "Security group for RAG app"
  vpc_id      = "vpc-12345678"

  # ISSUE: SSH open to the world
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # VULNERABILITY: SSH from anywhere
  }

  # ISSUE: All ports open to internal
  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/8"]
  }

  # ISSUE: Overly permissive egress
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]  # VULNERABILITY: All outbound traffic allowed
  }

  tags = {
    Name = "app-sg"
  }
}

# ============================================
# VULNERABILITY: RDS - No Encryption, Public
# ============================================
resource "aws_db_instance" "main" {
  identifier           = "acme-prod-db"
  engine               = "postgres"
  engine_version       = "14.7"
  instance_class       = "db.t3.medium"
  allocated_storage    = 100

  db_name              = "acme_prod"
  username             = "admin"
  password             = "SuperSecret123!"  # VULNERABILITY: Hardcoded password

  # ISSUE: Publicly accessible database
  publicly_accessible  = true  # VULNERABILITY: Public RDS

  # ISSUE: No encryption
  storage_encrypted    = false  # VULNERABILITY: Unencrypted storage

  # ISSUE: No deletion protection
  deletion_protection  = false

  # ISSUE: Backup retention too short
  backup_retention_period = 1

  skip_final_snapshot  = true

  tags = {
    Name        = "Production Database"
    Environment = "Production"
  }
}

# ============================================
# VULNERABILITY: IAM - Overly Permissive
# ============================================
resource "aws_iam_role" "app_role" {
  name = "rag-app-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

# ISSUE: Admin access policy
resource "aws_iam_role_policy" "app_policy" {
  name = "rag-app-policy"
  role = aws_iam_role.app_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "*"           # VULNERABILITY: Full admin access
        Resource = "*"           # VULNERABILITY: All resources
      }
    ]
  })
}

# ============================================
# VULNERABILITY: EC2 - No IMDSv2, Public IP
# ============================================
resource "aws_instance" "app_server" {
  ami           = "ami-0c55b159cbfafe1f0"
  instance_type = "t3.medium"

  subnet_id                   = "subnet-12345678"
  vpc_security_group_ids      = [aws_security_group.app_sg.id]
  associate_public_ip_address = true  # VULNERABILITY: Public IP

  # ISSUE: No IMDSv2 requirement
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "optional"  # VULNERABILITY: IMDSv1 allowed (SSRF risk)
  }

  # ISSUE: Unencrypted root volume
  root_block_device {
    encrypted = false  # VULNERABILITY: Unencrypted EBS
  }

  tags = {
    Name = "RAG App Server"
  }
}

# ============================================
# VULNERABILITY: CloudWatch Logs - No Encryption
# ============================================
resource "aws_cloudwatch_log_group" "app_logs" {
  name              = "/app/rag-chatbot"
  retention_in_days = 7  # ISSUE: Short retention

  # ISSUE: No KMS encryption
  # kms_key_id is not set = unencrypted logs
}

# ============================================
# VULNERABILITY: Lambda - No VPC, Old Runtime
# ============================================
resource "aws_lambda_function" "processor" {
  filename         = "lambda.zip"
  function_name    = "data-processor"
  role             = aws_iam_role.app_role.arn
  handler          = "index.handler"
  runtime          = "python3.7"  # VULNERABILITY: Deprecated runtime

  # ISSUE: No VPC configuration = internet accessible
  # ISSUE: No reserved concurrency = DoS risk

  environment {
    variables = {
      DB_PASSWORD = "SuperSecret123!"  # VULNERABILITY: Hardcoded secret
      API_KEY     = "sk_live_xxx"      # VULNERABILITY: Hardcoded API key
    }
  }
}
