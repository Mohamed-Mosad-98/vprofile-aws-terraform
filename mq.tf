# إنشاء Amazon MQ (RabbitMQ)
resource "aws_mq_broker" "vprofile_rmq" {
  broker_name        = "vprofile-rmq"
  engine_type        = "RabbitMQ"
  engine_version     = "3.13"
  host_instance_type = "mq.m5.large" # التعديل هنا للحجم المدعوم حالياً
  deployment_mode    = "SINGLE_INSTANCE"

  auto_minor_version_upgrade = true

  security_groups = [aws_security_group.vprofile_backend_sg.id]
  subnet_ids      = [aws_subnet.vprofile_private_subnets[0].id]

  user {
    username = "rabbitadmin"
    password = "GuestPassword123!"
  }

  tags = {
    Name = "vprofile-rmq"
  }
}