# 1. require_s3_bucket_encryption

## Control Description

All S3 buckets should have server_side_encryption enabled. 


## Step 1 - Review Control 

On the surface this sounds like a pretty easy policy, right? Let's take a closer look..

[aws_s3_bucket](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) 

Looking at the resource we can see that there is a `server_side_encryption_configuration` field that is now deprecated. It's been replaced by an actual `server_side_encryption_configuration` resource. Ideally this means that the Sentinel policy needs to check all `aws_s3_bucket` resources and make sure that they have a corresponding `s3_bucket_server_side_encryption_configuration` resource. 

> [!NOTE} 
> Since the `server_side_encryption_configuration` field is deprecated, the recommendation would be to ignore it completely and build the policy to only support using the standalone resource. However, this is a conversation to have with any organization writing policies to ensure that it aligns with their current/future use-cases. 

This creates a pretty common situation wherein the security control is for a specific resource, but in order to be complient the Sentinel policy needs to validate multiple resources that are "linked" together in some way. 

Looking at the terraform config in the documentation (below), the encryption resource looks to contain a reference back to the s3_bucket. This is probably the best place to start writing this policy. We'll need to get a list of all s3_bucket and encryption resources and make sure that every s3_bucket has a corresponding server_side_encryption resource.

```
resource "aws_s3_bucket" "mybucket" {
  bucket = "mybucket"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "example" {
  bucket = aws_s3_bucket.mybucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
    }
  }
}
```



## Step 2 - Create Terraform config and generate mocks


The following should be sufficient to get the info we're looking for. Code can be found in `./code/terraform/main.tf`
``` shell
resource "aws_s3_bucket" "mybucket" {
  bucket = "mybucket"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "example" {
  bucket = aws_s3_bucket.mybucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
    }
  }
}
```

> [!NOTE] If you need a refresher on how to get the mock data, you can find there here. 


The mock data we need for this policy is going to be a little different than before. That is because in this case we need to look at the _references_ field to get the corresponding s3_bucket address. This is how we're going to make sure that all s3_bucket resources have an encryption resource. 

The only mock that contains any reference data is going to be tfconfig/v2. 

``` shell
resources = {
	"aws_s3_bucket.mybucket": {
		"address": "aws_s3_bucket.mybucket",
		"config": {
			"bucket": {
				"constant_value": "mybucket",
			},
		},
		"count":               {},
		"depends_on":          [],
		"for_each":            {},
		"mode":                "managed",
		"module_address":      "",
		"name":                "mybucket",
		"provider_config_key": "aws",
		"provisioners":        [],
		"type":                "aws_s3_bucket",
	},
	"aws_s3_bucket_server_side_encryption_configuration.example": {
		"address": "aws_s3_bucket_server_side_encryption_configuration.example",
		"config": {
			"bucket": {
				"references": [
					"aws_s3_bucket.mybucket.id",
					"aws_s3_bucket.mybucket",
				],
			},
			"rule": [
				{
					"apply_server_side_encryption_by_default": [
						{
							"sse_algorithm": {
								"constant_value": "aws:kms",
							},
						},
					],
				},
			],
		},
		"count":               {},
		"depends_on":          [],
		"for_each":            {},
		"mode":                "managed",
		"module_address":      "",
		"name":                "example",
		"provider_config_key": "aws",
		"provisioners":        [],
		"type":                "aws_s3_bucket_server_side_encryption_configuration",
	},
}
```

If you look at the `aws_s3_bucket_server_side_encryption_configuration` resource you'll notice that `references` contains the address of an aws_s3_bucket resource. 

``` bash
			"bucket": {
				"references": [
					"aws_s3_bucket.mybucket.id",
					"aws_s3_bucket.mybucket",
				],
			},
```

Thinking through how we can compare the references to the aws_s3_bucket resource, we'll want to do a few things in the policy:

- Get a list of all `aws_s3_bucket` resources
- Get a list of all `aws_s3_bucket_server_side_encryption_configuration` resources
- Create a violations list for any `aws_s3_bucket` that does not have its address in the `bucket.references` field of the `...encryption_configuration` resource.


## Step 3 - Create base Sentinel directory structure

Let's start by setting up the base directory structure needed for the policy w/ tests. This isn't required, but is very helpful to have this setup before you write the policy so you can actually test as you're writing the code.

Initially, we will only have a single test to validate that the encrypted value is set, but later we'll come back and add more. 

Make sure to also copy your mock file into the mocks folder of the test. You can leave it with the default name, but I'd suggest renaming it to match the name of the test it is used in. 

```
.
├── require_s3_bucket_encryption.sentinel             <--- Sentinel Policy
└── test                                              <--- test folder
    └── require_s3_bucket_encryption                  <--- The test folder must match the name of the policy file 
        ├── encryption_enabled.hcl                    <--- Test file defining any imports and rules
        └── mocks
            └── encryption_enabled_tfconfig.sentinel    <--- Mock file.
```


The contents of the `encryption_enabled.hcl` file should look like this:

```

# The relative path to the mock file(s) used by the Sentinel policy. 

mock "tfconfig/v2" {
  module {
    source = "./mocks/encryption_enabled_tfconfig.sentinel"
  }
}


# The test to perform. In this case, we're saying that we want the main rule to be true. 

test {
    rules = {
        main = true
    }
}
```

## Step 4 - Write the Policy

### Base


Let's take the core componenets of the policy we already wrote in the 1st tutorial and use that as the base for this one. It's often much faster and easier to standardize policies if you keep as much as you can consistent across all of them. 

We'll go ahead and update it to pull the s3_bucket_resource's. And we might as well grab the encryption resources as well. 

``` bash
import "tfconfig/v2" as config
import "collection" as collection
import "collection/maps" as maps
import "report" as report

# Constants
const = {
    "policy_name": "require_s3_bucket_encryption",
    "message": "All S3 buckets must have bucket encryption enabled. This can be accomplished by using a aws_s3_bucket_server_side_encryption_configuration resource.",
}

# Collect all s3_bucket resources
s3_bucket_resources = filter tfconfig.resources as _, res {
    res.type is "aws_s3_bucket" and
    res.mode is "managed"
}

# Collect all s3_bucket resources
encryption_resources = filter tfconfig.resources as _, res {
    res.type is "aws_s3_bucket_server_side_encryption_configuration" and
    res.mode is "managed"
}


main = rule {
    violations is empty
}
```


### Get all encryption resource addresses

We have a couple options for comparing the addresses of the s3_bucket resource with the encryption resources. 

- Filter all the s3_buckets and for each resource loop through all the encryption objects to compare the addresses.
- Collect all the encryption resource addresses once and then filter the s3_buckets and compare against the static list. 

There are definitely more ways to accomplish this, but the second one above seems like it would be easy to implement and pretty efficient. 

Let's create a function to handle collecting all the addresses. It will need to take a list of all encryption resources and create a single list with all reference addresses to s3_buckets. 

``` js
import "tfconfig/v2" as config
import "collection" as collection
import "collection/maps" as maps
import "report" as report

// Constants
const = {
    "policy_name": "require_s3_bucket_encryption",
    "message": "All S3 buckets must have bucket encryption enabled. This can be accomplished by using a aws_s3_bucket_server_side_encryption_configuration resource.",
}

get_all_referenced_addresses = func(resources, loc) {
  all_addresses = []

  for resources as res {

    // There's no guarantee that the value of references is included, so
    // we use maps.get to set a default value to prevend undefined
    bucket_ref = maps.get(res, loc, {})

    // if the ref is empty, we can move to the next resource
    if bucket_ref is empty {
      continue
    }

    // Make sure to grab the second ref in the list without the label
    append(all_addresses, bucket_ref[1])
  }
}

// Collect all s3_bucket resources
s3_bucket_resources = filter tfconfig.resources as _, res {
  res.type is "aws_s3_bucket" and
  res.mode is "managed"
}

# Collect all s3_bucket resources
encryption_resources = filter tfconfig.resources as _, res {
  res.type is "aws_s3_bucket_server_side_encryption_configuration" and
  res.mode is "managed"
}


violations = collection.reject(
  s3_bucket_resources,
  func(){

  },
)

main = rule {
  violations is empty
}
```

# Build Violations

# We need to define an empty list since no violations would result in nothing being added to the violations.
violations = []

violations = collection.reject(
    aws_instance_resources,   # Pass in the collection of resources to evaluate
    func(instance) {     	  

		# Get the value for the root_block_device and set it to an empty list if not set or defined. 
		# Again there are multiple ways to do this, but maps.get with a default value is pretty clean.
        root_block_device = maps.get(instance, "values.root_block_device", [])

        # Catch the chance that the root_block_device isn't set and fail
        if length(root_block_device) < 1 {
            return false
        }
        
        # Check the value of `encrypted`. Since the value of encrypted can only be bool, we can just return it. If false is returned the resource will be added to the violation list.
        return root_block_device[0].encrypted
    },
)

main = rule {
    violations is empty
}
```

To validate that the violations are empty you can print them out. In more complex policies, I'll usually dump the resources at each stage just to make sure everything is as expected. 


This is also a good time to go ahead and add tests for all three use cases mentioned above. Here you can see I've added 2 more tests that will check for `encrypted = false` or the `root_block_device` not being set. 

``` bash
chris.lamendola@chris test % tree    
.
└── require_ec2_block_device_encryption
    ├── encryption_disabled.hcl
    ├── encryption_enabled.hcl
    ├── mocks
    │   ├── encryption_disabled_tfplan.sentinel
    │   ├── encryption_enabled_tfplan.sentinel
    │   └── root_block_not_set_tfplan.sentinel
    └── root_block_not_set.hcl

3 directories, 6 files
```

Ok great. Let's do a test and make sure that everything is passing. It'll be helpful later on to add `-verbose` so I'd get in the habbit of using it. Once we're printing out a bit more violation details we'll actually be able to see the output and make sure that we printing out what we need to.


``` bash
chris.lamendola@chris policies % sentinel test -verbose ./require_ec2_block_device_encryption.sentinel
PASS - ./require_ec2_block_device_encryption.sentinel
  PASS - test/require_ec2_block_device_encryption/encryption_disabled.hcl

    trace:
      require_ec2_block_device_encryption.sentinel:55:1 - Rule "main"
        Description:
          Main rule - Block ec2 instances that do not have
          root_block_device encryption enabled

        Value:
          false
  PASS - test/require_ec2_block_device_encryption/encryption_enabled.hcl

    trace:
      require_ec2_block_device_encryption.sentinel:55:1 - Rule "main"
        Description:
          Main rule - Block ec2 instances that do not have
          root_block_device encryption enabled

        Value:
          true
  PASS - test/require_ec2_block_device_encryption/root_block_not_set.hcl

    trace:
      require_ec2_block_device_encryption.sentinel:55:1 - Rule "main"
        Description:
          Main rule - Block ec2 instances that do not have
          root_block_device encryption enabled

        Value:
          false
1 tests completed in 2.293583ms
```

### Add Violation Messages

At this point the messages printed out to the user when a policy fails isn't very helpful. It doesn't tell them what resource failed or why.. And how can we expect them to fix an issue if we don't tell them what they did wrong? 

This is where that `report` module import is going to come into play. It will give us a _standardized_ way to display violation messages for all sentinel policies. I'm not a huge fan of how the formatting is done for this specific `report` module, but it'll at least give a starting point that can be customized later on. 

In order to utilize it, we will need to build a summary map with the basic information of the policy. The important part is really the "violations" key which iterates over each violation and prints out the address and the policy message. We'll then pass that summary to the report module to format it. 

``` bash

# Build Violation Message
summary = {
	"policy_name": const.policy_name,
	"violations": map violations as _, v {
		{
			"address":        v.address,
			"module_address": v.module_address,
			"message":        const.message,
		}
	},
}

print(report.generate_policy_report(summary))

```


Now when we do a `sentinel test -verbose` we should see additional information for each violation that looks like this:

``` bash 
      → → Overall Result: false

      This result means that not all resources passed the policy check and the protected behavior is not allowed for the policy require_ec2_block_device_encryption.

      Found 1 resource violations

      → Module name: root

         ↳ Resource Address: aws_instance.example
           | ✗ failed
           | All EC2 instances must have root_block_device encryption enabled.

```



## Step 5 - Final Test 

Before finishing make sure to do one final test to validate that the policyis successful for all scenarios. It's also recommended to have the testing be part of the checks in whichever CI tool is used. 

```bash
chris.lamendola@chris policies % sentinel test ./require_ec2_block_device_encryption.sentinel
PASS - ./require_ec2_block_device_encryption.sentinel
  PASS - test/require_ec2_block_device_encryption/encryption_disabled.hcl
  PASS - test/require_ec2_block_device_encryption/encryption_enabled.hcl
  PASS - test/require_ec2_block_device_encryption/root_block_not_set.hcl
1 tests completed in 2.310791ms
```



## Step 6 - Sentinel fmt

It's also advised (but I guess not required) to do a `sentinel fmt` before pushing any new policies up to a repo. 

```bash
chris.lamendola@chris policies % sentinel fmt $(find ./ -type f -name "*.sentinel") 
4 file(s) formatted.
```