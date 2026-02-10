# 1. Handling Resource References

## Control Description

All S3 buckets should have server_side_encryption enabled. 


## Step 1 - Review Control 

On the surface this sounds like a pretty easy policy, right? Let's take a closer look..

[aws_s3_bucket](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) 

Looking at the resource we can see that there is a `server_side_encryption_configuration` field that is now deprecated. It's been replaced by an actual `server_side_encryption_configuration` resource. Ideally this means that the Sentinel policy needs to check all `aws_s3_bucket` resources and make sure that they have a corresponding `s3_bucket_server_side_encryption_configuration` resource. 

> [!NOTE] 
> Since the `server_side_encryption_configuration` field is deprecated, the recommendation would be to ignore it completely and build the policy to only support using the standalone resource. However, this is a conversation to have with any organization writing policies to ensure that it aligns with their current/future use-cases. 

This creates a pretty common situation wherein the security control is for a specific resource, but in order to be compliant the Sentinel policy needs to validate multiple resources that are "linked" together in some way. 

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

> [!NOTE] 
> If you need a refresher on how to get the mock data, you can find them [here](../1_generating_and_using_mock_data/README.md). 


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


Let's take the core components of the policy we already wrote in the 1st tutorial and use that as the base for this one. It's often much faster and easier to standardize policies if you keep as much as you can consistent across all of them. 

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

We also need to handle _module_ addresses which are a bit tricky. Every resource within a module will have an address with the `module.<module_name.>` prefix.. However, the `references` field doesn't include the module path prefix, which means that when we try to check for corresponding resource we would end up not finding any matches. To remedy this, it's important to prepend the module prefix to the referenced resource addresses. 

``` js
get_all_referenced_addresses = func(resources, loc) {
  all_addresses = []

  for resources as _, res {

	if not strings.has_suffix(loc, ".references") {
		// Append .references to loc to access the references field if the user doesn't
    //   pass it in the loc arg
		loc = loc + ".references"
	}

  // There's no guarantee that the value of references is included, so
  // we use maps.get to set a default value to prevend undefined
  bucket_ref = maps.get(res, loc, {})

  // If the ref is empty, we can move to the next resource.
  // We can also skip any resources where the length of the references is less than 1 since
  //   that indicates the use of a variable, which isn't supported in this policy.
  if bucket_ref is empty or length(bucket_ref) < 2 {
      continue
  }

	ref_address = bucket_ref[1]

	if res.module_address is not "" {
		ref_address = res.module_address + "." + ref_address
	}
    append(all_addresses, ref_address)
  }
  
  return all_addresses
}
```

Using the function we can get the list of referenced s3_bucket address and store them in a variable to use later:
``` js
all_encrypted_bucket_addresses = get_all_referenced_addresses(s3_encryption_resources, "config.bucket")
```

Here's the full policy where we are currently. 

``` js
import "tfconfig/v2" as config
import "collection" as collection
import "collection/maps" as maps
import "report" as report
import "strings" as strings

// Constants
const = {
    "policy_name": "require_s3_bucket_encryption",
    "message": "All S3 buckets must have bucket encryption enabled. This can be accomplished by using a aws_s3_bucket_server_side_encryption_configuration resource.",
}

get_all_referenced_addresses = func(resources, loc) {
  all_addresses = []

  for resources as _, res {

	if not strings.has_suffix(loc, ".references") {
		// Append .references to loc to access the references field if the user doesn't
    //   pass it in the loc arg
		loc = loc + ".references"
	}

  // There's no guarantee that the value of references is included, so
  // we use maps.get to set a default value to prevend undefined
  bucket_ref = maps.get(res, loc, {})

  // If the ref is empty, we can move to the next resource.
  // We can also skip any resources where the length of the references is less than 1 since
  //   that indicates the use of a variable, which isn't supported in this policy.
  if bucket_ref is empty or length(bucket_ref) < 2 {
      continue
  }

	ref_address = bucket_ref[1]

	if res.module_address is not "" {
		ref_address = res.module_address + "." + ref_address
	}
    append(all_addresses, ref_address)
  }
  
  return all_addresses
}

// Collect all s3_bucket resources
s3_bucket_resources = filter tfconfig.resources as _, res {
  res.type is "aws_s3_bucket" and
  res.mode is "managed"
}

// Collect all s3_bucket resources
encryption_resources = filter tfconfig.resources as _, res {
  res.type is "aws_s3_bucket_server_side_encryption_configuration" and
  res.mode is "managed"
}

// Get all referenced bucket addresses from encryption resources
all_encrypted_bucket_addresses = get_all_referenced_addresses(s3_encryption_resources, "config.bucket")

violations = collection.reject(
  s3_bucket_resources,
  func(){
    //TODO
  },
)

main = rule {
  violations is empty
}
```

### Build Violation list


Lastly, we will need to build the violations list of all s3_bucket resources whose addresses are not in the `all_encrypted_bucket_addresses` collection. 

``` js
violations = []
violations = collection.reject(
	s3_bucket_resources,
	func(bucket) {

		# Check if the s3_bucket's address is in the list of encrypted buckets
		# If the bucket isn't encrypted, it's rejected and added to violations
		return all_encrypted_bucket_addresses contains bucket.address
	},
)
```

## Step 5 - Setup Testing Structure

Setup the test directory structure (if you haven't done so already). Ensure that you have your mock files (can be generated using the terraform code in the `code/terraform` directory). 

We will want two tests for this policy:

1) s3_bucket with a corresponding encryption resource
2) s3_bucket without a corresponding encryption resource

Additionally, since we're using referenced addresses, I highly suggest creating a simple terraform module to validate with each test case. 


``` bash
chris.lamendola@chris policies % tree   
.
├── require_s3_bucket_encryption.sentinel
└── test
    └── require_s3_bucket_encryption
        ├── encryption_disabled.hcl
        ├── encryption_enabled.hcl
        └── mocks
            ├── encryption_disabled_tfconfig.sentinel
            └── encryption_enabled_tfconfig.sentinel

4 directories, 5 files
```

## Step 6 - Final Tests

Let's actually run the sentinel test now and validate that both tests pass.

``` js
chris.lamendola@chris policies % sentinel test --verbose
PASS - require_s3_bucket_encryption.sentinel
  PASS - test/require_s3_bucket_encryption/encryption_disabled.hcl


    logs:
      → → Overall Result: false

      This result means that not all resources passed the policy check and the protected behavior is not allowed for the policy require_s3_bucket_encryption.

      Found 2 resource violations

      → Module name: root

         ↳ Resource Address: aws_s3_bucket.mybucket
           | ✗ failed
           | All AWS S3 Buckets should have server side encryption enabled.

      → Module name: module.test-module

         ↳ Resource Address: module.test-module.aws_s3_bucket.module-bucket
           | ✗ failed
           | All AWS S3 Buckets should have server side encryption enabled.
    trace:
      require_s3_bucket_encryption.sentinel:87:1 - Rule "main"
        Description:
          Main rule - Block s3 buckets without encryption enabled

        Value:
          false
  PASS - test/require_s3_bucket_encryption/encryption_enabled.hcl


    logs:
      → → Overall Result: true

      This result means that all resources have passed the policy check for the policy require_s3_bucket_encryption.

      ✓ Found 0 resource violations
    trace:
      require_s3_bucket_encryption.sentinel:87:1 - Rule "main"
        Description:
          Main rule - Block s3 buckets without encryption enabled

        Value:
          true
1 tests completed in 2.056042ms
```


## Step 6 - Sentinel fmt

Lastly we'll do a `sentinel fmt` before pushing the code to any repos. 

```bash
chris.lamendola@chris policies % sentinel fmt $(find ./ -type f -name "*.sentinel") 
4 file(s) formatted.
```