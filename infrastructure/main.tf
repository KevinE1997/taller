provider "aws" {
  region = "us-east-1"
}

# --- 0. Datos de Red ---
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# --- 1.Security Groups ---

# SG para el Balanceador
resource "aws_security_group" "lb_sg" {
  name        = "alb-security-group"
  description = "Permitir trafico HTTP al balanceador"
  vpc_id      = data.aws_vpc.default.id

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
}

# SG para las Instancias
resource "aws_security_group" "app_sg" {
  name        = "app-security-group"
  description = "Seguridad para instancias de aplicacion"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.lb_sg.id] # Solo desde el LB
  }
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # SSH para debug
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# SG para la Base de Datos
resource "aws_security_group" "db_sg" {
  name        = "db-security-group"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port       = 27017
    to_port         = 27017
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id] # Solo desde la App
  }
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- 2. Base de Datos (Instancia Fija) ---
resource "aws_instance" "db_server" {
  ami           = "ami-0c7217cdde317cfec" # Ubuntu 22.04 (us-east-1)
  instance_type = "t3.micro"
  security_groups = [aws_security_group.db_sg.name]
  
  tags = {
    Name = "Proyecto-DB-Mongo"
  }

  user_data = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y docker.io
              docker run -d -p 27017:27017 --name mongodb mongo:latest
              EOF
}

# --- 3. Load Balancer (ALB) ---
resource "aws_lb" "app_lb" {
  name               = "mi-proyecto-lb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.lb_sg.id]
  subnets            = data.aws_subnets.default.ids
}

resource "aws_lb_target_group" "app_tg" {
  name     = "mi-proyecto-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.default.id
  
  health_check {
    path = "/" # El LB revisará si el Frontend responde
  }
}

resource "aws_lb_listener" "front_end" {
  load_balancer_arn = aws_lb.app_lb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
}

# --- 4. Auto Scaling Group (ASG) ---

# Plantilla de Lanzamiento (Launch Template)
resource "aws_launch_template" "app_lt" {
  name_prefix   = "app-template"
  image_id      = "ami-0c7217cdde317cfec" # Ubuntu 22.04
  instance_type = "t3.micro"
  
  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.app_sg.id]
  }

  # Script de inicio
  user_data = base64encode(<<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y docker.io
              
              
              docker run -d -p 3000:3000 \
                -e DB_HOST=${aws_instance.db_server.private_ip} \
                k3vin97/taller-clase-back

              docker run -d -p 80:80 \
                k3vin97/taller-clase-front
              EOF
  )
}

# El Grupo de Autoescalado
resource "aws_autoscaling_group" "app_asg" {
  desired_capacity    = 3
  max_size            = 5
  min_size            = 3
  vpc_zone_identifier = data.aws_subnets.default.ids
  target_group_arns   = [aws_lb_target_group.app_tg.arn]

  launch_template {
    id      = aws_launch_template.app_lt.id
    version = "$Latest"
  }
}

# --- 5. Output Final ---
output "url_del_balanceador" {
  value = "http://${aws_lb.app_lb.dns_name}"
}