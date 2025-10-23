# VPC e Subnet

resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  tags = { Name = "devops-lab-vpc"}
}

resource "aws_subnet" "public" {
  vpc_id    =   aws_vpc.main.id
  cidr_block =  "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone = "us-east-1a"
  tags = { Name = "devops-lab-subnet"}
}


# Security Group

resource "aws_security_group" "allow_web" {
  vpc_id = aws_vpc.main.id
  name = "allow_web"

  ingress {
    description = "Allow HTTP"
    from_port = 5000
    to_port = 5000
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow SSH"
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
}

# Ec2 instance

resource "aws_instance" "web" {
  ami = "ami-0c55b159cbfafe1f0"
  instance_type = "t2.micro"
  subnet_id = aws_subnet.public.id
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

resource "aws_db_instance" "postgres" {
  identifier = "devops-lab-db"
  engine = "postgres"
  instance_class = "db.t3.micro"
  allocated_storage = 20
  db_name = "appdb"
  username = "appuser"
  password = "apppass123"
  skip_final_snapshot = true
  publicly_accessible = false
  vpc_security_group_ids = [aws_security_group.allow_web.id]
  db_subnet_group_name = aws_db_subnet_group.main.name
}

resource "aws_db_subnet_group" "main" {
  name = "devops-lab-db-subnet-group"
  subnet_ids = [aws_subnet.public.id]
}