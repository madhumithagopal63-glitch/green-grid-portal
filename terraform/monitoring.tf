resource "aws_sns_topic" "alerts" {
  name = "greengrid-${var.environment}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alarm_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

resource "aws_cloudwatch_metric_alarm" "status_check" {
  alarm_name          = "greengrid-${var.environment}-ec2-status-check"
  alarm_description   = "EC2 instance status checks failed; investigate application and host health."
  namespace           = "AWS/EC2"
  metric_name         = "StatusCheckFailed"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 2
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  dimensions          = { InstanceId = aws_instance.portal.id }
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "cpu" {
  alarm_name          = "greengrid-${var.environment}-high-cpu"
  alarm_description   = "CPU has exceeded 80% for ten minutes; review host sizing and request volume."
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = 80
  comparison_operator = "GreaterThanOrEqualToThreshold"
  dimensions          = { InstanceId = aws_instance.portal.id }
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "application_health" {
  alarm_name          = "greengrid-${var.environment}-application-health"
  alarm_description   = "The portal health endpoint has failed; inspect application logs and deployment."
  namespace           = "GreenGrid/Portal"
  metric_name         = "HealthCheckFailed"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_dashboard" "portal" {
  dashboard_name = "GreenGrid-${var.environment}"
  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric", x = 0, y = 0, width = 12, height = 6,
        properties = {
          title   = "EC2 CPU utilization"
          view    = "timeSeries"
          region  = var.aws_region
          period  = 300
          metrics = [["AWS/EC2", "CPUUtilization", "InstanceId", aws_instance.portal.id]]
        }
      },
      {
        type = "metric", x = 12, y = 0, width = 12, height = 6,
        properties = {
          title   = "EC2 instance status checks"
          view    = "timeSeries"
          region  = var.aws_region
          period  = 60
          metrics = [["AWS/EC2", "StatusCheckFailed", "InstanceId", aws_instance.portal.id]]
        }
      },
      {
        type = "metric", x = 0, y = 6, width = 12, height = 6,
        properties = {
          title   = "Application health check failures (1 = unhealthy)"
          view    = "timeSeries"
          region  = var.aws_region
          period  = 60
          metrics = [["GreenGrid/Portal", "HealthCheckFailed"]]
        }
      }
    ]
  })
}
