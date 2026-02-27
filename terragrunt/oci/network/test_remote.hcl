include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/oci/network"
}

inputs = {
  compartment_id = get_env("TF_VAR_compartment_id", "")
  vcn_name       = "test-vcn"
}
