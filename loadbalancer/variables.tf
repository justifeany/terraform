variable "db-server" {
    description = "database servers"
    type = list(string)
   
}
variable "app-server" {
    description = "application servers"
    type = list(string)
  
}
variable "aws_region" {
  description = "The AWS region to deploy resources in"
  type        = string
}

variable "profile" {
  description = "Profile for AWS CLI"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "subnet_az_a_cidr" {
  description = "CIDR block for the Subnet in Availability Zone A"
  type        = string
}

variable "subnet_az_b_cidr" {
  description = "CIDR block for the Subnet in Availability Zone B"
  type        = string
}

variable "subnet_az_c_cidr" {
  description = "CIDR block for the Subnet in Availability Zone C"
  type        = string
}
variable "cluster_name" {
  description = "The name to use for all the cluster resources"
  type = string
}

variable "db_remote_state_bucket" {
  description = "The name of the S3 bucket for the database's remote state"
  type = string
}

variable "db_remote_state_key" {
  description = "The path for the database's remote state in S3"
  type = string  
}


variable "server_port" {
  description = "The port the server will use for HTTP requests"
  type = number
}

variable "instance_type" {
  description = "The instance type for the EC2 instances"
  type = string
}

variable "min_size" {
  description = "The minimum size of the Auto Scaling group"
  type = number
}

variable "max_size" {
  description = "The maximum size of the Auto Scaling group"
  type = number
}