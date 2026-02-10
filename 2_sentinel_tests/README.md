# Sentinel Tests

## Overview

`sentinel test` can be used to validate policies as they are being developed and provide a repeatable way to do basic validation in a CI pipeline. 

At the bare minimum, tests should be included for both a success and fail scenario.

## Directory Structure

Tests must follow a very specific structure for the test command to function. 

```
.
├── require_ec2_block_device_encryption.sentinel      <--- Sentinel Policy
└── test                                              <--- Test folder (must be named "test")
    └── require_ec2_block_device_encryption           <--- The test folder must match the name of the policy file 
        ├── encryption_enabled.hcl                    <--- Test file defining any imports and rules
        ├── encryption_disabled.hcl                   <--- Test file defining any imports and rules
        └── mocks
            └── encryption_enabled_tfplan.sentinel    <--- Mock file with encryption enabled
            └── encryption_disabled_tfplan.sentinel   <--- Mock file with encryption disabled
```

## Test definition HCL file

The test definition HCL files includes the following:

- Any imports of modules
- Mock file paths
- Any rules to be tested.


``` js

// Importing any shared modules. Relative path from the HCL file to the module's sentinel file.
import "module" "report" {
    source = "../../../modules/report/report.sentinel"
}


// The relative path to the mock file(s) used by the Sentinel policy. 

mock "tfplan/v2" {
  module {
    source = "./mocks/encryption_disabled_tfplan.sentinel"
  }
}


// The test to perform. In this case, we're saying that we want the main rule to be true. 
// If your policy has multiple rules, you can add them here as well to test different scenarios.
test {
    rules = {
        main = false
    }
}

```

## Running a test

Testing is done by running `sentinel test` in the same directory where your sentinel files reside. Running this from a directory with multiple sentinel policy files will result in tests being run for all. You cannot run sentinel test against a policy-set (unfortunately).

You can also run `sentinel test <policy_file>` to run a test for a specific policy.

Example:

``` bash
chris.lamendola@chris policies % sentinel test
PASS - require_ec2_block_device_encryption.sentinel
  PASS - test/require_ec2_block_device_encryption/encryption_disabled.hcl
  PASS - test/require_ec2_block_device_encryption/encryption_enabled.hcl
  PASS - test/require_ec2_block_device_encryption/root_block_not_set.hcl
1 tests completed in 3.146ms
```

Adding the `--verbose` flag will output the policy evaluation along with any print messages inside of the policy. This can be very helpful during policy development where you might want to use debug print statements to validate. 