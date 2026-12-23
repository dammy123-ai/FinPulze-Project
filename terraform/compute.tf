resource "aws_instance" "server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.small"
  key_name               = aws_key_pair.key.key_name
  vpc_security_group_ids = [aws_security_group.web.id]
  iam_instance_profile   = aws_iam_instance_profile.profile.name
  user_data              = file("${path.module}/user_data.sh")

  root_block_device {
    volume_size = 20
  }

  tags = { Name = "finpulze-server" }

  lifecycle {
    ignore_changes = [ami]
  }
}

resource "aws_eip" "ip" {
  instance = aws_instance.server.id
}

resource "aws_cloudwatch_metric_alarm" "cpu" {
  alarm_name          = "finpulze-cpu-high"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 1
  threshold           = 80
  comparison_operator = "GreaterThanThreshold"
  dimensions          = { InstanceId = aws_instance.server.id }
}
