
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.cluster_name}-vpc"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.cluster_name}-igw"
  }
}

# Subnets in each Availability Zone
resource "aws_subnet" "subnet_az_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.subnet_az_a_cidr
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.cluster_name}-subnet-az-a"
  }
}

resource "aws_subnet" "subnet_az_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.subnet_az_b_cidr
  availability_zone       = "${var.aws_region}b"
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.cluster_name}-subnet-az-b"
  }
}

resource "aws_subnet" "subnet_az_c" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.subnet_az_c_cidr
  availability_zone       = "${var.aws_region}c"
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.cluster_name}-subnet-az-c"
  }
}

# Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${var.cluster_name}-public-rt"
  }
}

# Route Table Associations
resource "aws_route_table_association" "subnet_az_a_association" {
  subnet_id      = aws_subnet.subnet_az_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "subnet_az_b_association" {
  subnet_id      = aws_subnet.subnet_az_b.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "subnet_az_c_association" {
  subnet_id      = aws_subnet.subnet_az_c.id
  route_table_id = aws_route_table.public.id
}


resource "aws_launch_template" "asg-temp" {
  image_id = "ami-0a7d80731ae1b2435"
  instance_type = var.instance_type

  network_interfaces {
    associate_public_ip_address = true
    security_groups = [aws_security_group.instance.id]
  }

  user_data = base64encode(<<-EOF
              #!/bin/bash
              echo "Hello, World" > index.html
              nohup busybox httpd -f -p ${var.server_port} &
              EOF
  )

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.cluster_name}-instance"
    }
  }
}


resource "aws_security_group" "instance" {
  name = "${var.cluster_name}-sg"
  vpc_id      = aws_vpc.main.id
}

resource "aws_security_group_rule" "allow_server_http_inbound" {
  type = "ingress"
  security_group_id = aws_security_group.instance.id
  from_port = var.server_port
  to_port = var.server_port
  protocol = local.tcp_protocol
  cidr_blocks = local.all_ips
}

resource "aws_security_group_rule" "allow_server_http_outbound" {
  type = "egress"
  security_group_id = aws_security_group.instance.id
  from_port = var.server_port
  to_port = var.server_port
  protocol = local.tcp_protocol
  cidr_blocks = local.all_ips
}

resource "aws_autoscaling_group" "asg-app" {
  name                = "${var.cluster_name}-asg"
  launch_template {
    id      = aws_launch_template.asg-temp.id
    version = "$Latest"
  }
  
  vpc_zone_identifier = [
    aws_subnet.subnet_az_a.id,
    aws_subnet.subnet_az_b.id,
    aws_subnet.subnet_az_c.id
  ]

  target_group_arns = [aws_lb_target_group.app-tg.arn]
  health_check_type = "ELB"

  min_size = var.min_size
  max_size = var.max_size

  tag {
    key = "Name"
    value = "${var.cluster_name}-asg-server"
    propagate_at_launch = true
  }
}

resource "aws_security_group" "lb-sg" {
  name = "${var.cluster_name}-lb-sg"
  vpc_id      = aws_vpc.main.id
}

resource "aws_security_group_rule" "allow_http_inbound" {
  type = "ingress"
  security_group_id = aws_security_group.lb-sg.id

  from_port = local.http_port
  to_port = local.http_port
  protocol = local.tcp_protocol
  cidr_blocks = local.all_ips
}

resource "aws_security_group_rule" "allow_all_outbound" {
  type = "egress"
  security_group_id = aws_security_group.lb-sg.id

  from_port = local.any_port
  to_port = local.any_port
  protocol = local.any_protocol
  cidr_blocks = local.all_ips
}

resource "aws_lb" "app-lb" {
  name = "${var.cluster_name}-lb"
  load_balancer_type = "application"
  subnets            = [
    aws_subnet.subnet_az_a.id,
    aws_subnet.subnet_az_b.id,
    aws_subnet.subnet_az_c.id
  ]
  security_groups = [aws_security_group.lb-sg.id]
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.app-lb.arn
  port = local.http_port
  protocol = "HTTP"

  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "404: page not found"
      status_code = 404
    }
  }
}



resource "aws_lb_target_group" "app-tg" {
  name = "${var.cluster_name}-tg"
  port = var.server_port
  protocol = "HTTP"
  vpc_id = aws_vpc.main.id

  health_check {
    path = "/"
    protocol = "HTTP"
    matcher = "200"
    interval = 15
    timeout = 3
    healthy_threshold = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_listener_rule" "app-lstner" {
  listener_arn = aws_lb_listener.http.arn
  priority = 100

  condition {
    path_pattern {
      values = ["*"]
    }
  }
  action {
    type = "forward"
    target_group_arn = aws_lb_target_group.app-tg.arn
  }
}

data "terraform_remote_state" "db" {
  backend = "s3"

  config = {
    bucket = var.db_remote_state_bucket
    key    = var.db_remote_state_key
    region = var.aws_region
    profile = var.profile
  
  }
}

locals {
  http_port = 80
  any_port = 0
  any_protocol = "-1"
  tcp_protocol = "tcp"
  all_ips = ["0.0.0.0/0"]
}




