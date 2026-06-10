variable "aws_region" {
  type = string
}

variable "s3_scripts_bucket_base_name" {
  type = string
}

variable "s3_temp_bucket_base_name" {
  type = string
}

variable "s3_output_bucket_base_name" {
  type = string
}

variable "glue_role_base_name" {
  type = string
}

variable "glue_job_names" {
  type = list(string)
  validation {
    condition     = length(var.glue_job_names) == 3
    error_message = "glue_job_names must contain exactly 3 names."
  }
}

variable "rds_sg_base_name" {
  type = string
}

variable "db_subnet_group_base_name" {
  type = string
}

variable "db_instance_base_name" {
  type = string
}

variable "db_engine_version" {
  type = string
}

variable "db_instance_class" {
  type = string
}

variable "db_name" {
  type = string
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}
