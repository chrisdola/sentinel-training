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

> [!NOTE] If you need a refresher on how to get the mock data, you can find there here. 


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

> [!NOTE] The reason for adding the check for `mode` = `managed` is because datasources will have the same `type` as resources. In this case (and the majority of policies) we don't need to check datasources.. just resources.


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


