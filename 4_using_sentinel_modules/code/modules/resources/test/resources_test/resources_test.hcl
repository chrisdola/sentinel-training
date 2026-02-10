import "module" "resources" {
    source = "../../resources.sentinel"
}


# The relative path to the mock file(s) used by the Sentinel policy. 

mock "tfconfig/v2" {
  module {
    source = "./mocks/resources_tfconfig.sentinel"
  }
}


# The test to perform. In this case, we're saying that we want the main rule to be true. 

test {
    rules = {
        main = true
        s3_resources_exist = true
        non_existent_resources = true
    }
}