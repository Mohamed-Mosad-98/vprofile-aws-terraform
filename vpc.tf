# 1. إنشاء الـ VPC الأساسية
resource "aws_vpc" "vprofile_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "vprofile-vpc"
  }
}

# 2. إنشاء Internet Gateway (بوابة الإنترنت)
resource "aws_internet_gateway" "vprofile_igw" {
  vpc_id = aws_vpc.vprofile_vpc.id

  tags = {
    Name = "vprofile-igw"
  }
}

# 3. إنشاء 2 Public Subnets (عشان الـ Load Balancer)
resource "aws_subnet" "vprofile_public_subnets" {
  count                   = 2
  vpc_id                  = aws_vpc.vprofile_vpc.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "vprofile-public-subnet-${count.index + 1}"
  }
}

# 4. إنشاء 2 Private Subnets (عشان الـ EC2 والـ RDS والـ Memcached)
resource "aws_subnet" "vprofile_private_subnets" {
  count             = 2
  vpc_id            = aws_vpc.vprofile_vpc.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 2)
  availability_zone = var.azs[count.index]

  tags = {
    Name = "vprofile-private-subnet-${count.index + 1}"
  }
}

# 5. إنشاء Elastic IP و NAT Gateway (عشان السيرفرات في الـ Private تطلع إنترنت)
resource "aws_eip" "vprofile_nat_eip" {
  domain = "vpc"
}

resource "aws_nat_gateway" "vprofile_nat_gw" {
  allocation_id = aws_eip.vprofile_nat_eip.id
  subnet_id     = aws_subnet.vprofile_public_subnets[0].id # بنحطه في أول Public Subnet

  tags = {
    Name = "vprofile-nat"
  }
}

# 6. إعداد الـ Route Tables (جداول التوجيه)
# Public Route Table
resource "aws_route_table" "vprofile_public_rt" {
  vpc_id = aws_vpc.vprofile_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.vprofile_igw.id
  }
  tags = {
    Name = "vprofile-public-rt"
  }
}

# ربط الـ Public Route Table بالـ Public Subnets
resource "aws_route_table_association" "vprofile_public_assoc" {
  count          = 2
  subnet_id      = aws_subnet.vprofile_public_subnets[count.index].id
  route_table_id = aws_route_table.vprofile_public_rt.id
}

# Private Route Table
resource "aws_route_table" "vprofile_private_rt" {
  vpc_id = aws_vpc.vprofile_vpc.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.vprofile_nat_gw.id
  }
  tags = {
    Name = "vprofile-private-rt"
  }
}

# ربط الـ Private Route Table بالـ Private Subnets
resource "aws_route_table_association" "vprofile_private_assoc" {
  count          = 2
  subnet_id      = aws_subnet.vprofile_private_subnets[count.index].id
  route_table_id = aws_route_table.vprofile_private_rt.id
} 