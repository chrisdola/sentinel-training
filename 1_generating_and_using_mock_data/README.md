# Lesson 1: Generating Mock Data

Sentinel has access to quite a bit of information during a terraform plan/apply. This data can be viewed/accessed via Sentinel mock files. 


## What are Sentinel Mocks?

Sentinel Mock files are essentially the plan/config data that Terraform has made available to Sentinel when evaluating a set of terraform configuration files. This data is split out into multiple files based on the type and how Terraform is using it.


Mock files are provided in a single tgz file created for every plan in TFE or TFC. There is no native way to generate mock files using the Terraform CLI. We’ll go over how to get mock files in the next section, but for now let’s review what each file contains.

Here are the files that are created in the mock zip: 
    ![](images/mock-file-names.png)


Only the tfrun and *-v2 files should be used. The other non-v2 files are legacy formats for pre-terraform v0.12 and were supposed to have been removed in August 2025. 

Here is an overview of the different files and their uses.


| Mock Name | Data that is included | Uses |
| :---- | :---- | :---- |
| tfrun | <ul><li>Workspace-level runtime info</li><li> Project-level runtime info</li><li>Workspace variable names/types</li><li>Org name </li><li>Run specific metadata (run id, is\_destroy, etc)</li></ul> | <ul><li>Evaluating workspace tags</li><li>Preventing certain variables from being used at the workspace level on-destroy only policies</li></ul> |
| tfplan | <ul><li>Planned changes to resources</ul></li>  | <ul><li>Generally most commonly used by policies</ul></li> |
| tfconfig | <ul><li>A representation of the terraform configuration being evaluated</ul></li> | <ul><li>The only way to access `references` between different resources</ul></li>|


The documentation goes over each import/mock type in 
[Sentinel Mock Types](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/policy-enforcement/import-reference)


## Getting mock data
As mentioned in the previous section, mock files can be downloaded directly from the TFE/TFC workspace. It is only available after a plan is completed. 

### Generate the mocks

In order to generate the mock data, a terraform plan/apply needs to be initated in a workspace with valid Terraform code. 

### Downloading from UI
1. Log in to TFE/TFC
2. Access the workspace where the plan was executed
3. Click on Runs
4. Click on the latest run that you want to evaluate
5. Expand the plan details
    ![](images/mock-download-ui.png)
6. Click “Download Sentinel mocks”

## Downloading using API

[/plan-exports API docs](https://developer.hashicorp.com/terraform/cloud-docs/api-docs/plan-exports#plan-exports-api-reference)

Mock files can also be downloaded using the API however, it’s much more cumbersome. This really wouldn't be advisable, though, but I've included it just in case.

``` bash
#!/bin/bash

# Set to run ID
RUN_ID=run-Z6vGPsRAZGcZnxx5

## Note - if you access the plan in the UI after the plan and *before* making the API calls, this section can be skipped. 

# Get the plan ID
PLAN_ID=$(curl -s \
  --header "Authorization: Bearer $TOKEN" \
  https://app.terraform.io/api/v2/runs/${RUN_ID}/plan | jq -r '.data.id')

# Create a plan export payload
cat <<EOF > payload.json 
{
  "data": {
    "type": "plan-exports",
    "attributes": {
      "data-type": "sentinel-mock-bundle-v0"
    },
    "relationships": {
      "plan": {
        "data": {
          "id": "${PLAN_ID}",
          "type": "plans"
        }
      }
    }
  }
} 
EOF

# Create the plan export
# Note that this just triggers the export process. It will not be available 
#   to download until the status is "finished".

curl \
  --header "Authorization: Bearer $TOKEN" \
  --header "Content-Type: application/vnd.api+json" \
  https://app.terraform.io/api/v2/plan-exports/${PE_ID} | jq

## End skip section ##

# Get the plan-export ID
PE_ID=$(curl -s \
  --header "Authorization: Bearer $TOKEN" \
  https://app.terraform.io/api/v2/runs/${RUN_ID}/plan | jq -r '.data.relationships.exports.data[0].id')

# Download and save
curl \
--header "Authorization: Bearer $TOKEN" \
--header "Content-Type: application/vnd.api+json" \
--location \
https://app.terraform.io/api/v2/plan-exports/${PE_ID}/download \
--output export.tar.gz
```

## Using mock data 

Mock data is used during policy development to validate that your policies behave as expected. To use mock data, you must import the appropriate data type into your policy using an import statement. We'll cover how to configure the mock file paths in Sentinel tests later.

For now, the important thing to understand is the syntax for importing and accessing this data in your policy.

The following example imports the tfplan data and makes it accessible via the `tfplan` alias. 

``` js
import "tfplan/v2" as tfplan
```

So if our tfplan data contains the following information:

``` js
planned_values = {
	"outputs": {},
	"resources": {
		"aws_s3_bucket.mybucket": {
			"address":        "aws_s3_bucket.mybucket",
			"depends_on":     [],
			"deposed_key":    "",
			"index":          null,
			"mode":           "managed",
			"module_address": "",
			"name":           "mybucket",
			"provider_name":  "registry.terraform.io/hashicorp/aws",
			"tainted":        false,
			"type":           "aws_s3_bucket",
			"values": {
				"bucket":        "mybucket",
				"force_destroy": false,
				"region":        "us-east-1",
				"tags":          null,
				"timeouts":      null,
			},
		},
    }
}
```

We can now access the resources by using:

```js
tfplan.planned_values.resources
```

