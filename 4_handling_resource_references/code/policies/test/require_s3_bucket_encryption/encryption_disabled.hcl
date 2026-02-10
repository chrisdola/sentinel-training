import "module" "report" {
    source = "../../../modules/report/report.sentinel"
}


# The relative path to the mock file(s) used by the Sentinel policy. 

mock "tfconfig/v2" {
  module {
    source = "./mocks/encryption_disabled_tfconfig.sentinel"
  }
}


# The test to perform. In this case, we're saying that we want the main rule to be true. 

test {
    rules = {
        main = false
    }
}