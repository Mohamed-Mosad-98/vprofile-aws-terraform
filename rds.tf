# 1. تجميع الـ Private Subnets عشان نحط فيهم الداتابيز
resource "aws_db_subnet_group" "vprofile_rds_subnet_group" {
  name       = "vprofile-rds-subnet-group"
  subnet_ids = aws_subnet.vprofile_private_subnets[*].id

  tags = {
    Name = "vprofile-rds-subnet-group"
  }
}

# 2. إنشاء قاعدة البيانات (RDS MySQL)
resource "aws_db_instance" "vprofile_rds" {
  identifier          = "vprofile-db"
  allocated_storage   = 20
  engine              = "mysql"
  engine_version      = "8.0"         # أحدث نسخة مستقرة
  instance_class      = "db.t3.micro" # متوافقة مع الـ Free Tier
  db_name             = "accounts"    # اسم الداتابيز زي ما الأبلكيشن طالب
  username            = "root"        # زي ما الأبلكيشن طالب
  password            = "vprodbpass"  # زي ما الأبلكيشن طالب
  skip_final_snapshot = true          # عشان لما نمسح البروجكت يتمسح فوراً وميعملش Backup يعطلنا

  vpc_security_group_ids = [aws_security_group.vprofile_backend_sg.id] # ربطها بـ Security Group الباك إند
  db_subnet_group_name   = aws_db_subnet_group.vprofile_rds_subnet_group.name

  tags = {
    Name = "vprofile-rds"
  }
}