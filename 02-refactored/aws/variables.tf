# Values the console picked, which differ in every sandbox. scripts/import-aws.sh writes them to
# session.auto.tfvars along with imports.tf.

variable "bucket_name" {
  description = "Name of the data bucket the console created (finch-clickops-<random>)."
  type        = string

  validation {
    condition     = can(regex("^finch-clickops-[a-z0-9]+$", var.bucket_name))
    error_message = "bucket_name must be finch-clickops- followed by lowercase letters or digits."
  }
}

variable "ami_id" {
  description = "AMI the instance was launched from. Changing it replaces the instance, so it is pinned rather than looked up."
  type        = string

  validation {
    condition     = can(regex("^ami-[0-9a-f]+$", var.ami_id))
    error_message = "ami_id must be an AMI ID (ami-...)."
  }
}

variable "availability_zones" {
  description = "The two zones the console put the subnets in, in sorted order."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) == 2
    error_message = "availability_zones must list two zones."
  }
}
