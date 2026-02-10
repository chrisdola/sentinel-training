# 1. require_ec2_block_device_encryption

## Control Description

All EC2 instances should have their root block device encryption enabled. 


## Step 1 - Review Control 

This control is pretty straight forward. We know that it will involve ec2 instance, so let's take a look at the ec2 resource first. 

[aws_instance](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance) 

Looking at the resource we can see that there is a `root_block_device` block with an `encrypted` field. 

![ec2_root_block_encryption](images/ec2_root_encryption_doc.png)

We can also see that the it's optional and that the default value is `false`.

## Step 2 - Create Terraform config and generate mocks

Now that we know which resource we are going to be using, let's take a first stab at putting together the terraform code that we can use to generate the Sentinel mock files. 


The following should be sufficient to get the info we're looking for. Code can be found in `./code/terraform/main.tf`
``` shell
data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  owners = ["099720109477"]
}

resource "aws_instance" "example" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  root_block_device {
    encrypted = true
  }
}
```

> [!NOTE] 
> If you need a refresher on how to get the mock data, you can find them [here](../1_generating_and_using_mock_data/README.md). 


Since we will just need to evaluate a single plan-time value, let's use the tfplan-v2 mock file - specifically the planned_values. 

``` shell
planned_values = {
	"outputs": {},
	"resources": {
		"aws_instance.example": {
			"address":        "aws_instance.example",
			"depends_on":     [],
			"deposed_key":    "",
			"index":          null,
			"mode":           "managed",
			"module_address": "",
			"name":           "example",
			"provider_name":  "registry.terraform.io/hashicorp/aws",
			"tainted":        false,
			"type":           "aws_instance",
			"values": {
				"ami": "ami-0030e4319cbf4dbf2",
				"credit_specification": [],
				"force_destroy":        false,
				"get_password_data":    false,
				"hibernation":          null,
				"instance_type":        "t3.micro",
				"launch_template":      [],
				"region":               "us-east-1",
				"root_block_device": [
					{
						"delete_on_termination": true,
						"encrypted":             true,
						"tags":                  null,
					},
				],
				"source_dest_check":           true,
				"tags":                        null,
				"timeouts":                    null,
				"user_data":                   null,
				"user_data_replace_on_change": false,
				"volume_tags":                 null,
			},
		},
	},
}
```

As expected, we can see that the root_block_device is set with `encrypted` to `true`. 

At this point we know:
- The resource that will be targeted for this policy
- The attribute that will need to be evaluated for compliance

That's good enough to start writing the policy. 

## Step 3 - Create base Sentinel directory structure

Let's start by setting up the base directory structure needed for the policy w/ tests. This isn't required, but is very helpful to have this setup before you write the policy so you can actually test as you're writing the code.

Initially, we will only have a single test to validate that the encrypted value is set, but later we'll come back and add more. 

Make sure to also copy your mock file into the mocks folder of the test. You can leave it with the default name, but I'd suggest renaming it to match the name of the test it is used in. 

```
.
├── require_ec2_block_device_encryption.sentinel      <--- Sentinel Policy
└── test                                              <--- test folder
    └── require_ec2_block_device_encryption           <--- The test folder must match the name of the policy file 
        ├── encryption_enabled.hcl                    <--- Test file defining any imports and rules
        └── mocks
            └── encryption_enabled_tfplan.sentinel    <--- Mock file.
```


The contents of the `encryption_enabled.hcl` file should look like this:

```

# The relative path to the mock file(s) used by the Sentinel policy. 

mock "tfplan/v2" {
  module {
    source = "./mocks/encryption_enabled_tfplan.sentinel"
  }
}


# The test to perform. In this case, we're saying that we want the main rule to be true. 

test {
    rules = {
        main = true
    }
}
```

## Step 4 - Write the Policy (finally, right?)

### Imports

We need to define the imports that will be used. We can start with the tfplan import and add more as we go. We have to import the tfplan/v2 specifically so Sentinel knows what it is evaluating against.

``` bash
import "tfplan/v2" as tfplan
```

Oh, we'll also probably need to interact with maps and collections while reading the mock data, so let's pull them in as well. 


``` bash
import "tfplan/v2" as tfplan
import "collection" as collection
import "collection/maps" as maps
```

We're also going to need to format the policy output so that it's actuall readable. Let's pull in a generic module called `report` that will handle taking the policy output and formatting it. 

``` bash
import "tfplan/v2" as tfplan
import "collection" as collection
import "collection/maps" as maps
import "report" as report
```

### Add Constants

Constants aren't required, but provide a much more readable way of listing reusable or standard values.

We should add a few for the policy_name and also for the message that will be sent to the user if any resources fail the policy check.

```bash
# Constants
const = {
    "policy_name": "require_ec2_block_device_encryption",
    "message": "All EC2 instances must have root_block_device encryption enabled.",
}
```

### Build list of `aws_instance` resources

The next thing we'll need to do is build the list of resources to evaluate. To do this, we'll use the [filter](https://developer.hashicorp.com/sentinel/docs/language/collection-operations) expression to filter the resources based on the boolean expression we define. So any resources that the expression returns `true` for will be added to the collection.

In this case we're saying that we want to filter all the resources in the `planned_values = {}` block of the tfplan/v2 mock file. If the resource's `type` is `aws_instance` __AND__ `mode` is `managed`, it will be added to aws_instance_resources.

> [!NOTE] 
> The reason for adding the check for `mode` = `managed` is because datasources will have the same `type` as resources. In this case (and the majority of policies) we don't need to check datasources.. just resources.


``` bash
import "tfplan/v2" as tfplan
import "collection" as collection
import "collection/maps" as maps
import "report" as report

# Constants
const = {
    "policy_name": "require_ec2_block_device_encryption",
    "message": "All EC2 instances must have root_block_device encryption enabled.",
}

# Build resource list
aws_instance_resources = filter tfplan.planned_values.resources as _, instance {
    instance.type is "aws_instance" and
    instance.mode is "managed"
}
```

Let's add a print statement and run a `sentinel test` to make sure we are capturing the instances in `aws_instance_resources`.

We also need to add the main rule so that the Sentinel policy actually works. For now don't worry about this and let's just set it to false so the test fails and prints logs. 

``` bash
import "tfplan/v2" as tfplan
import "collection" as collection
import "collection/maps" as maps
import "report" as report

# Constants
const = {
    "policy_name": "require_ec2_block_device_encryption",
    "message": "All EC2 instances must have root_block_device encryption enabled.",
}

# Build resource list
aws_instance_resources = filter tfplan.planned_values.resources as _, instance {
    instance.type is "aws_instance" and
    instance.mode is "managed"
}

main = rule {
    false
}
```

Perfect. If we look at the logs we can see that it's capturing all of the aws_instance resource. 


This is certainly not always a required step, but it can be very helpful to validate that the data in is correct. 

``` bash
chris.lamendola@chris policies % sentinel test ./require_ec2_block_device_encryption.sentinel
FAIL - ./require_ec2_block_device_encryption.sentinel
  FAIL - test/require_ec2_block_device_encryption/encryption_enabled.hcl
    expected "main" to be true, got: false

    logs:
      {"aws_instance.example": {"address": "aws_instance.example", "depends_on": [], "deposed_key": "", "index": null, "mode": "managed", "module_address": "", "name": "example", "provider_name": "registry.terraform.io/hashicorp/aws", "tainted": false, "type": "aws_instance", "values": {"ami": "ami-0030e4319cbf4dbf2", "credit_specification": [], "force_destroy": false, "get_password_data": false, "hibernation": null, "instance_type": "t3.micro", "launch_template": [], "region": "us-east-1", "root_block_device": [{"delete_on_termination": true, "encrypted": true, "tags": null}], "source_dest_check": true, "tags": null, "timeouts": null, "user_data": null, "user_data_replace_on_change": false, "volume_tags": null}}}

    trace:
      require_ec2_block_device_encryption.sentinel:54:1 - Rule "main"
        Description:
          Main rule - Block ec2 instances that do not have
          root_block_device encryption enabled

        Value:
          false
```

### Build Violations List

Now that we've built the collection of resources we need to evaluate we can actually start writing the part of the policy that checks whether the policies comply with the control and adds them to a list of violating resources. 

In this case, we need to check each aws_instance_resources and make sure that `values.root_block_device[0].encrypted` is set to true. 

It's also very important to handle all possible configuration options for the resource being evaluated. In this case I think that would be the following:

- No root_block_device is specified. 
- Encrypted is set to `false`
- Encrypted is set to `true`

There are numerous different ways of building a violations list. In this example we'll use `collection.reject` to iterate over each resource in `aws_instance_resources` and add them to the violations list if the predicate function returns `false`. I prefer to use `collection.reject` for the simple fact that it allows the use of more complex logic inside the predicate function. 

We'll also go ahead and change the main rule to be based on the violations list being empty or not. An empty violations list means that all of the resources are compliant with the policy (if everything is working correctly). 

```bash
import "tfplan/v2" as tfplan
import "collection" as collection
import "collection/maps" as maps
import "report" as report

# Constants
const = {
    "policy_name": "require_ec2_block_device_encryption",
    "message": "All EC2 instances must have root_block_device encryption enabled.",
}

# Build resource list
aws_instance_resources = filter tfplan.planned_values.resources as _, instance {
    instance.type is "aws_instance" and
    instance.mode is "managed"
}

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