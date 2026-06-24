variable "name" {}
variable "project" {}
variable "environment" {}
variable "acm_certificate_arn" {}
variable "aliases" {
  type = list(string)
}
variable "redirect_to" {}
variable "log_retention" {
  type    = number
  default = 30
}