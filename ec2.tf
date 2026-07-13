# =========================================================
# IAM Role For AWS Systems Manager (SSM)
# =========================================================

resource "aws_iam_role" "vprofile_ssm_role" {
  name = "vprofile-ssm-role"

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

# =========================================================
# Attach SSM Managed Policy
# =========================================================

resource "aws_iam_role_policy_attachment" "vprofile_ssm_attach" {
  role       = aws_iam_role.vprofile_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# =========================================================
# IAM Instance Profile
# =========================================================

resource "aws_iam_instance_profile" "vprofile_ssm_profile" {
  name = "vprofile-ssm-profile"
  role = aws_iam_role.vprofile_ssm_role.name
}

# =========================================================
# Ubuntu 22.04 AMI
# =========================================================

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = [
      "ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"
    ]
  }
}

# =========================================================
# vProfile Application EC2 Instances
# =========================================================

resource "aws_instance" "vprofile_app" {
  count = 2

  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  subnet_id = aws_subnet.vprofile_private_subnets[count.index].id

  vpc_security_group_ids = [
    aws_security_group.vprofile_ec2_sg.id
  ]

  iam_instance_profile = aws_iam_instance_profile.vprofile_ssm_profile.name

  # =======================================================
  # User Data
  # Replace EC2 Instance When User Data Changes
  # =======================================================

  user_data                   = file("${path.module}/userdata.sh")
  user_data_replace_on_change = true

  tags = {
    Name = "vprofile-app-${count.index + 1}"
  }
}

# =========================================================
# Attach EC2 Instances To ALB Target Group
# =========================================================

resource "aws_lb_target_group_attachment" "vprofile_tg_attach" {
  count = 2

  target_group_arn = aws_lb_target_group.vprofile_tg.arn

  target_id = aws_instance.vprofile_app[count.index].id

  port = 8080
}