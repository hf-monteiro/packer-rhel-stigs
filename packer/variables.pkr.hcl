variable "region" {
  type    = string
  default = "us-east-1" #default region 
}

variable "instance_type" {
  type    = string
  default = "t3.medium" #EC2 size (the STIG role runs dnf and aide; t3.micro is too small)
}

variable "ami_name" {
  type    = string
  default = "rhel9-stig"
}

variable "base_ami" {
  type    = string
  default = "ami-00000w0000" #RHEL 9 source AMI ID information (you can find that information on your AWS account)
}

variable "subnet_id" {
  type    = string
  default = "subnet-00000w0000" #subnet ID information (you can find that information on your AWS account)
}

variable "security_group_id" {
  type    = string
  default = "sg-00000w0000" #SG ID information (you can find that information on your AWS account)
}

variable "stig_severity_tags" {
  type        = list(string)
  description = "STIG severity tiers to apply: high_severity (CAT I), medium_severity (CAT II), low_severity (CAT III)"
  default     = ["high_severity", "medium_severity", "low_severity"]
}
