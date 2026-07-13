# 1. تجميع الـ Private Subnets عشان نحط فيهم الكاش
resource "aws_elasticache_subnet_group" "vprofile_ec_subnet_group" {
  name       = "vprofile-ec-subnet-group"
  subnet_ids = aws_subnet.vprofile_private_subnets[*].id
}

# 2. إنشاء ElastiCache Memcached
resource "aws_elasticache_cluster" "vprofile_memcached" {
  cluster_id         = "vprofile-memcached"
  engine             = "memcached"
  node_type          = "cache.t3.micro"
  num_cache_nodes    = 1
  port               = 11211
  subnet_group_name  = aws_elasticache_subnet_group.vprofile_ec_subnet_group.name
  security_group_ids = [aws_security_group.vprofile_backend_sg.id]

  tags = {
    Name = "vprofile-memcached"
  }
}