resource "aws_vpc" "myvpc" {
  cidr_block = var.cidr
}

# ---------------------------------------------------------------------------
# Subnets: public subnets hold only the ALB and NAT gateway;
# the web servers live in private subnets with no public IPs.
# ---------------------------------------------------------------------------

resource "aws_subnet" "sub1" {
  vpc_id            = aws_vpc.myvpc.id
  cidr_block        = "10.0.0.0/24"
  availability_zone = "ap-south-1a"

  tags = {
    Name = "public-sub1"
  }
}

resource "aws_subnet" "sub2" {
  vpc_id            = aws_vpc.myvpc.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "ap-south-1b"

  tags = {
    Name = "public-sub2"
  }
}

resource "aws_subnet" "private1" {
  vpc_id                  = aws_vpc.myvpc.id
  cidr_block              = "10.0.10.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = false

  tags = {
    Name = "private-sub1"
  }
}

resource "aws_subnet" "private2" {
  vpc_id                  = aws_vpc.myvpc.id
  cidr_block              = "10.0.11.0/24"
  availability_zone       = "ap-south-1b"
  map_public_ip_on_launch = false

  tags = {
    Name = "private-sub2"
  }
}

# ---------------------------------------------------------------------------
# Routing: public subnets -> Internet Gateway; private subnets -> NAT gateway
# (outbound only, so instances can install packages and reach SSM).
# ---------------------------------------------------------------------------

resource "aws_internet_gateway" "myIGW" {
  vpc_id = aws_vpc.myvpc.id
}

resource "aws_route_table" "myRT" {
  vpc_id = aws_vpc.myvpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myIGW.id
  }

  tags = {
    Name = "public-rt"
  }
}

resource "aws_route_table_association" "RTassociation1" {
  subnet_id      = aws_subnet.sub1.id
  route_table_id = aws_route_table.myRT.id
}

resource "aws_route_table_association" "RTassociation2" {
  subnet_id      = aws_subnet.sub2.id
  route_table_id = aws_route_table.myRT.id
}

resource "aws_eip" "nat" {
  domain = "vpc"
}

# Single NAT gateway to keep lab costs down. For production, use one per AZ.
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.sub1.id

  tags = {
    Name = "nat-gw"
  }

  depends_on = [aws_internet_gateway.myIGW]
}

resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.myvpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "private-rt"
  }
}

resource "aws_route_table_association" "private1" {
  subnet_id      = aws_subnet.private1.id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_route_table_association" "private2" {
  subnet_id      = aws_subnet.private2.id
  route_table_id = aws_route_table.private_rt.id
}

# ---------------------------------------------------------------------------
# Security groups: internet -> ALB on 80 only; ALB -> web servers on 80 only.
# No SSH ingress anywhere — shell access is via SSM Session Manager.
# ---------------------------------------------------------------------------

resource "aws_security_group" "alb_sg" {
  name        = "alb-sg"
  description = "Public HTTP to the load balancer"
  vpc_id      = aws_vpc.myvpc.id

  ingress {
    description = "HTTP from the internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTP to targets inside the VPC"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.cidr]
  }

  tags = {
    Name = "alb-sg"
  }
}

resource "aws_security_group" "mySG" {
  name        = "web-sg"
  description = "Web servers: HTTP from the ALB only"
  vpc_id      = aws_vpc.myvpc.id

  ingress {
    description     = "HTTP from the ALB only"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    description = "Outbound via NAT for package installs and SSM"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "Web-sg"
  }
}

# ---------------------------------------------------------------------------
# IAM: instance role so SSM Session Manager replaces SSH.
# ---------------------------------------------------------------------------

resource "aws_iam_role" "ssm_role" {
  name = "cloudforge-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm_profile" {
  name = "cloudforge-ec2-ssm-profile"
  role = aws_iam_role.ssm_role.name
}

resource "aws_s3_bucket" "mybucket" {
  bucket = "myunique-bucket-12345"
}

# ---------------------------------------------------------------------------
# Web servers in private subnets (no public IP).
# ---------------------------------------------------------------------------

resource "aws_instance" "webserver1" {
  ami                         = "ami-0e35ddab05955cf57"
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.private1.id
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.mySG.id]
  iam_instance_profile        = aws_iam_instance_profile.ssm_profile.name
  user_data                   = base64encode(file("userdata.sh"))

  tags = {
    Name = "myfirstec2"
  }

  depends_on = [aws_route_table_association.private1]
}

resource "aws_instance" "webserver2" {
  ami                         = "ami-0e35ddab05955cf57"
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.private2.id
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.mySG.id]
  iam_instance_profile        = aws_iam_instance_profile.ssm_profile.name
  user_data                   = base64encode(file("userdata2.sh"))

  tags = {
    Name = "mysecondec2"
  }

  depends_on = [aws_route_table_association.private2]
}

# ---------------------------------------------------------------------------
# Application Load Balancer in the public subnets.
# ---------------------------------------------------------------------------

resource "aws_lb" "my_alb" {
  name               = "my-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = [aws_subnet.sub1.id, aws_subnet.sub2.id]

  tags = {
    name = "web"
  }
}

resource "aws_lb_target_group" "my_target_group" {
  name     = "my-target-group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.myvpc.id

  health_check {
    path     = "/"
    protocol = "HTTP"
    port     = "traffic-port"
  }
}

resource "aws_lb_target_group_attachment" "attachment1" {
  target_group_arn = aws_lb_target_group.my_target_group.arn
  target_id        = aws_instance.webserver1.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "attachment2" {
  target_group_arn = aws_lb_target_group.my_target_group.arn
  target_id        = aws_instance.webserver2.id
  port             = 80
}

resource "aws_lb_listener" "front_end" {
  load_balancer_arn = aws_lb.my_alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.my_target_group.arn
  }
}

output "load_balancer_dns" {
  value = aws_lb.my_alb.dns_name
}

output "ssm_connect_webserver1" {
  description = "Open a shell on web server 1 without SSH"
  value       = "aws ssm start-session --target ${aws_instance.webserver1.id}"
}
