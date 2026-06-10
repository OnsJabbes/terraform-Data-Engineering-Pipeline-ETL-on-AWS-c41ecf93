output "random_suffix" {
  value = random_string.suffix.result
}

output "glue_scripts_bucket_name" {
  value = aws_s3_bucket.glue_scripts.bucket
}

output "temp_data_bucket_name" {
  value = aws_s3_bucket.temp_data.bucket
}

output "output_data_bucket_name" {
  value = aws_s3_bucket.output_data.bucket
}

output "glue_test_script_1_s3_uri" {
  value = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script_1.key}"
}

output "glue_test_script_2_s3_uri" {
  value = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script_2.key}"
}

output "glue_test_script_3_s3_uri" {
  value = "s3://${aws_s3_bucket.glue_scripts.bucket}/${aws_s3_object.glue_test_script_3.key}"
}

output "glue_role_arn" {
  value = aws_iam_role.glue.arn
}

output "glue_job_1_name" {
  value = aws_glue_job.job1.name
}

output "glue_job_2_name" {
  value = aws_glue_job.job2.name
}

output "glue_job_3_name" {
  value = aws_glue_job.job3.name
}

output "glue_job_1_arn" {
  value = aws_glue_job.job1.arn
}

output "glue_job_2_arn" {
  value = aws_glue_job.job2.arn
}

output "glue_job_3_arn" {
  value = aws_glue_job.job3.arn
}

output "rds_instance_address" {
  value = aws_db_instance.postgres.address
}

output "rds_instance_endpoint" {
  value = aws_db_instance.postgres.endpoint
}

output "rds_instance_port" {
  value = aws_db_instance.postgres.port
}

output "rds_instance_arn" {
  value = aws_db_instance.postgres.arn
}

output "rds_instance_id" {
  value = aws_db_instance.postgres.id
}

output "rds_db_name" {
  value = aws_db_instance.postgres.db_name
}

output "rds_username" {
  value = aws_db_instance.postgres.username
}

output "rds_password" {
  value     = var.db_password
  sensitive = true
}

output "rds_security_group_id" {
  value = aws_security_group.rds.id
}

output "rds_subnet_group_name" {
  value = aws_db_subnet_group.rds.name
}
