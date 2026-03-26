output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = aws_ecr_repository.app.repository_url
}

output "app_runner_service_url" {
  description = "App Runner service URL"
  value       = "https://${aws_apprunner_service.app.service_url}"
}

output "app_runner_service_arn" {
  description = "App Runner service ARN"
  value       = aws_apprunner_service.app.arn
}

output "hello_world_endpoint" {
  description = "Full HelloWorld endpoint URL"
  value       = "https://${aws_apprunner_service.app.service_url}/HelloWorld"
}
