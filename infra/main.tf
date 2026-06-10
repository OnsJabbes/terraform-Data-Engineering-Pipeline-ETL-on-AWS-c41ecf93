
# ─────────────────────────────────────────────────────────────────────────────
# Remote backend — state stored in S3, locking via DynamoDB
# (Provisioned by the bootstrap/ folder)
# ─────────────────────────────────────────────────────────────────────────────
terraform {
  backend "s3" {
    bucket         = "tfstate-data-engineering-pipeline-etl-on-aws-chk26bm2"
    key            = "infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tflock-data-engineering-pipeline-etl-on-aws-chk26bm2"
    encrypt        = true
  }
}

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

resource "random_string" "suffix" {
  length  = 18
  lower   = true
  upper   = false
  numeric = true
  special = false
}

locals {
  random_suffix = random_string.suffix.result

  glue_script_keys = {
    job1 = "scripts/${var.glue_job_names[0]}.py"
    job2 = "scripts/${var.glue_job_names[1]}.py"
    job3 = "scripts/${var.glue_job_names[2]}.py"
  }
}

resource "aws_s3_bucket" "glue_scripts" {
  bucket = "${var.s3_scripts_bucket_base_name}-${local.random_suffix}"
}

resource "aws_s3_bucket" "temp_data" {
  bucket = "${var.s3_temp_bucket_base_name}-${local.random_suffix}"
}

resource "aws_s3_bucket" "output_data" {
  bucket = "${var.s3_output_bucket_base_name}-${local.random_suffix}"
}

resource "aws_s3_object" "glue_test_script_1" {
  bucket       = aws_s3_bucket.glue_scripts.id
  key          = local.glue_script_keys.job1
  content      = <<-EOF
print("Hello from TEST script 1")
EOF
  content_type = "text/x-python"
}

resource "aws_s3_object" "glue_test_script_2" {
  bucket       = aws_s3_bucket.glue_scripts.id
  key          = local.glue_script_keys.job2
  content      = <<-EOF
print("Hello from TEST script 2")
EOF
  content_type = "text/x-python"
}

resource "aws_s3_object" "glue_test_script_3" {
  bucket       = aws_s3_bucket.glue_scripts.id
  key          = local.glue_script_keys.job3
  content      = <<-EOF
print("Hello from TEST script 3")
EOF
  content_type = "text/x-python"
}

resource "aws_iam_role" "glue" {
  name = "${var.glue_role_base_name}-${local.random_suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "glue.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_admin" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_security_group" "rds" {
  name        = "${var.rds_sg_base_name}-${local.random_suffix}"
  description = "Open SG for Glue to RDS testing"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_subnet_group" "rds" {
  name       = "${var.db_subnet_group_base_name}-${local.random_suffix}"
  subnet_ids = data.aws_subnets.default.ids

  tags = {
    Name = "${var.db_subnet_group_base_name}-${local.random_suffix}"
  }
}

resource "aws_db_instance" "postgres" {
  identifier                   = "${var.db_instance_base_name}-${local.random_suffix}"
  engine                       = "postgres"
  engine_version               = var.db_engine_version
  instance_class               = var.db_instance_class
  allocated_storage            = 20
  max_allocated_storage        = 100
  db_name                      = var.db_name
  username                     = var.db_username
  password                     = var.db_password
  port                         = 5432
  publicly_accessible          = true
  multi_az                     = false
  storage_encrypted            = true
  skip_final_snapshot          = true
  delete_automated_backups     = true
  backup_retention_period      = 0
  auto_minor_version_upgrade   = true
  vpc_security_group_ids       = [aws_security_group.rds.id]
  db_subnet_group_name         = aws_db_subnet_group.rds.name
  apply_immediately            = true
  deletion_protection          = false
  performance_insights_enabled = false
}

resource "aws_glue_job" "job1" {
  name              = "${var.glue_job_names[0]}-${local.random_suffix}"
  role_arn          = aws_iam_role.glue.arn
  glue_version      = "5.0"
  max_retries       = 0
  timeout           = 60
  number_of_workers = 2
  worker_type       = "G.1X"

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script_1.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-metrics"                   = ""
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-continuous-log-filter"     = "true"
    "--TempDir"                          = "s3://${aws_s3_bucket.temp_data.bucket}/temp/"
    "--INPUT_BUCKET"                     = aws_s3_bucket.temp_data.bucket
    "--OUTPUT_BUCKET"                    = aws_s3_bucket.output_data.bucket
    "--DB_HOST"                          = aws_db_instance.postgres.address
    "--DB_PORT"                          = tostring(aws_db_instance.postgres.port)
    "--DB_NAME"                          = aws_db_instance.postgres.db_name
    "--DB_USER"                          = aws_db_instance.postgres.username
    "--DB_PASSWORD"                      = aws_db_instance.postgres.password
  }

  lifecycle {
    ignore_changes = [tags_all]
  }
}

resource "aws_glue_job" "job2" {
  name              = "${var.glue_job_names[1]}-${local.random_suffix}"
  role_arn          = aws_iam_role.glue.arn
  glue_version      = "5.0"
  max_retries       = 0
  timeout           = 60
  number_of_workers = 2
  worker_type       = "G.1X"

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script_2.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-metrics"                   = ""
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-continuous-log-filter"     = "true"
    "--TempDir"                          = "s3://${aws_s3_bucket.temp_data.bucket}/temp/"
    "--INPUT_BUCKET"                     = aws_s3_bucket.temp_data.bucket
    "--OUTPUT_BUCKET"                    = aws_s3_bucket.output_data.bucket
    "--DB_HOST"                          = aws_db_instance.postgres.address
    "--DB_PORT"                          = tostring(aws_db_instance.postgres.port)
    "--DB_NAME"                          = aws_db_instance.postgres.db_name
    "--DB_USER"                          = aws_db_instance.postgres.username
    "--DB_PASSWORD"                      = aws_db_instance.postgres.password
  }

  lifecycle {
    ignore_changes = [tags_all]
  }
}

resource "aws_glue_job" "job3" {
  name              = "${var.glue_job_names[2]}-${local.random_suffix}"
  role_arn          = aws_iam_role.glue.arn
  glue_version      = "5.0"
  max_retries       = 0
  timeout           = 60
  number_of_workers = 2
  worker_type       = "G.1X"

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script_3.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-metrics"                   = ""
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-continuous-log-filter"     = "true"
    "--TempDir"                          = "s3://${aws_s3_bucket.temp_data.bucket}/temp/"
    "--INPUT_BUCKET"                     = aws_s3_bucket.temp_data.bucket
    "--OUTPUT_BUCKET"                    = aws_s3_bucket.output_data.bucket
    "--DB_HOST"                          = aws_db_instance.postgres.address
    "--DB_PORT"                          = tostring(aws_db_instance.postgres.port)
    "--DB_NAME"                          = aws_db_instance.postgres.db_name
    "--DB_USER"                          = aws_db_instance.postgres.username
    "--DB_PASSWORD"                      = aws_db_instance.postgres.password
  }

  lifecycle {
    ignore_changes = [tags_all]
  }
}
