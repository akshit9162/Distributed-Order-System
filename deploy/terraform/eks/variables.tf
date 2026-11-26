variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "name" {
  type    = string
  default = "order-system"
}

variable "node_instance_type" {
  description = "t3.large (2 vCPU, 8 GiB) fits the whole system on two nodes"
  type        = string
  default     = "t3.large"
}

variable "node_count" {
  type    = number
  default = 2
}

variable "node_max" {
  description = "Upper bound for the node group, so HPA scale-outs have room"
  type        = number
  default     = 4
}
