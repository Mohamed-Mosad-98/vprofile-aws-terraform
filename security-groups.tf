# 1. Security Group للـ Load Balancer (مفتوح للإنترنت)
resource "aws_security_group" "vprofile_alb_sg" {
  name        = "vprofile-alb-sg"
  description = "Allow HTTP traffic from the internet"
  vpc_id      = aws_vpc.vprofile_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "vprofile-alb-sg"
  }
}

# 2. Security Group للـ EC2 (مقفول، بيستقبل بس من الـ Load Balancer)
resource "aws_security_group" "vprofile_ec2_sg" {
  name        = "vprofile-ec2-sg"
  description = "Allow traffic only from ALB"
  vpc_id      = aws_vpc.vprofile_vpc.id

  ingress {
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.vprofile_alb_sg.id] # هنا السر! مفيش IPs، بنسمح للـ SG بتاع الـ ALB بس
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "vprofile-ec2-sg"
  }
}

# 3. Security Group لخدمات الباك إند (RDS, ElastiCache, Amazon MQ)
resource "aws_security_group" "vprofile_backend_sg" {
  name        = "vprofile-backend-sg"
  description = "Allow traffic only from EC2 instances"
  vpc_id      = aws_vpc.vprofile_vpc.id

  # MySQL (RDS)
  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.vprofile_ec2_sg.id]
  }

  # Memcached (ElastiCache)
  ingress {
    from_port       = 11211
    to_port         = 11211
    protocol        = "tcp"
    security_groups = [aws_security_group.vprofile_ec2_sg.id]
  }

  # RabbitMQ (Amazon MQ)
  ingress {
    from_port       = 5671
    to_port         = 5671
    protocol        = "tcp"
    security_groups = [aws_security_group.vprofile_ec2_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "vprofile-backend-sg"
  }
}