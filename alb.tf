# 1. إنشاء الـ Target Group (المجموعة اللي هنحط فيها سيرفرات الـ EC2 لاحقاً)
resource "aws_lb_target_group" "vprofile_tg" {
  name     = "vprofile-tg"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.vprofile_vpc.id

  # إعدادات الـ Health Check عشان يتأكد إن السيرفرات شغالة ومش واقعة
  health_check {
    path                = "/login" # هيعمل تيست على صفحة اللوجين
    protocol            = "HTTP"
    matcher             = "200" # لو السيرفر رد بـ 200 يبقى سليم
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

# 2. إنشاء الـ Application Load Balancer (ALB)
resource "aws_lb" "vprofile_alb" {
  name               = "vprofile-alb"
  internal           = false # false معناه إنه بيستقبل من الإنترنت
  load_balancer_type = "application"

  # ربطه بالـ Security Group بتاع الـ ALB اللي عملناه قبل كده
  security_groups = [aws_security_group.vprofile_alb_sg.id]

  # وضعه في الـ Public Subnets
  subnets = aws_subnet.vprofile_public_subnets[*].id

  tags = {
    Name = "vprofile-alb"
  }
}

# 3. إنشاء Listener (عشان يسمع للترافيك اللي جاي على بورت 80 ويوجهه للـ Target Group)
resource "aws_lb_listener" "vprofile_listener" {
  load_balancer_arn = aws_lb.vprofile_alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.vprofile_tg.arn
  }
}