# VPC e Subnet

resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  tags = { Name = "devops-lab-vpc"}
}

# Subnet pública A
resource "aws_subnet" "public_a" {
  vpc_id    =   aws_vpc.main.id
  cidr_block =  "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone = "us-east-1a"
  tags = { Name = "devops-lab-public-a"}
}

# Subnet pública B
resource "aws_subnet" "public_b" {
  vpc_id = aws_vpc.main.id
  cidr_block = "10.0.2.0/24"
  map_customer_owned_ip_on_launch = true
  availability_zone = "us-east-1b"
  tags = { Name = "devops-lab-public-b"}
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws.vpc.main.id
  tags = { Name = "devops-lab-igw"}
}

# Tabela de rotas pública
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "devops-lab-rt-public"}
}

# Tabelas de rotas e subnets
resource "aws_route_table_association" "a" {
  subnet_id = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "name" {
  subnet_id = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}


# Security Group

resource "aws_security_group" "web" {
  vpc_id = aws_vpc.main.id
  name = "devops-lab-sg-web"

  ingress {
    description = "HTTP (Flask)"
    from_port = 5000
    to_port = 5000
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH"
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "devops-lab-sg-web"}
}

# SG para RDS
resource "aws_security_group" "db" {
  vpc_id = aws_vpc.main.id
  name   = "devops-lab-sg-db"

  ingress {
    description     = "PostgreSQL"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "devops-lab-sg-db" }
}

# Ec2 instance

data "aws_ami" "ubuntu" {
  most_recent = true
  owners = ["099720109477"]

  filter {
    name = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# Instancia EC2
resource "aws_instance" "web" {
  ami = data.aws_ami.ubuntu.id
  instance_type = "t2.micro"
  subnet_id = aws_subnet.public_a.id
  vpc_security_group_ids = [aws_security_group.allow_web.id]
  key_name = "AKIA5JJK7FIA5OLTULBR"

  user_data = <<-EOF
            #!/bin/bash
            apt update -y
            apt install -y docker.io git
            systemctl start docker
            systemctl enable docker
            git clone https://github.com/juliutux/devops-lab.git /opt/devops-lab
            cd /opt/devops-lab/app
            docker build -t flaskapp .
            docker run -d -p 5000:5000 flaskapp
            EOF

  tags = { Name = "devops-lab-web"}  
}

# RDS PostgreSQL

resource "aws_db_subnet_group" "main" {
  name       = "devops-lab-db-subnet-group"
  subnet_ids = [aws_subnet.public_a.id, aws_subnet.public_b.id]
  tags       = { Name = "devops-lab-db-subnet-group" }
}

resource "aws_db_instance" "postgres" {
  identifier             = "devops-lab-db"
  engine                 = "postgres"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  db_name                = "appdb"
  username               = "appuser"
  password               = var.db_password
  skip_final_snapshot    = true
  publicly_accessible    = false
  vpc_security_group_ids = [aws_security_group.db.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name
  backup_retention_period = 1

  tags = { Name = "devops-lab-db" }
}

output "ec2_public_ip" {
  description = "IP público da instância EC2"
  value       = aws_instance.web.public_ip
}

output "rds_endpoint" {
  description = "Endpoint do banco de dados PostgreSQL"
  value       = aws_db_instance.postgres.address
}