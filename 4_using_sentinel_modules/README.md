# 4. Using Sentinel Modules

## Overview
This tutorial will focus on writing, testing, and consuming sentinel modules. 


## What are Sentinel modules?

Sentinel modules are reusable sets of code that can be imported into policies for reuse. This helps reduce the amount of duplicate code across a large set of policies. It can also greatly increase the speed at which new policies can be developed. 

In fact, we've been using a custom module in all the Sentinel policies we've written so far: `report`. This module is responsible for taking the list of violations and displaying them to the user in a way that is consistently formatted. 

> [!INFO]
> Realistically, all policies should have at least a shared reporting module that standardizes the violation reporting across all policies. 

## Using a module

Using a module requires two pieces:

1) The module needs to be imported to the policy set in the sentinel.hcl file or to each test HCL file via a `import "module"` block. 

    The source field must be the relative path to the module. 

    ``` js
    import "module" "report" {
        source = "./modules/report/report.sentinel"
    }
    ```



2) The module must be imported into the policy

    ``` js
    import "report" as report
    ``` 

## Writing a module

If you've been paying attention to the policies we have written so far, you'd notice that we have included something in all of the policies so far that could be pulled out into a module. 

Every single policy has had some variation of the following code used to retrieve the resources from the mock data. 

``` js
s3_bucket_resources = filter tfconfig.resources as _, res {
	res.type is "aws_s3_bucket" and
		res.mode is "managed"
}
```

Realistically we don't want every single person writing a policy to have to rewrite this.. What if they forget to filter based on the `mode` as well? 

Let's crate a new generic module to handle retrieving resources. 

To start, we create a new directory under `modules` names `resources`. Then we create a new sentinel file called `resources.sentinel`.

Inside the `resources.sentinel` file we can define the following function:

``` js
get_resources_by_type = func(resources, type) {
    result = filter resources as _, res {
        res.type is type and
        res.mode is "managed"
    }
    return result
}
```

This takes two arguments:
1) `resources` - a collection of resources to filter for the specified type
2) `type` - The type of resource to filter by. 

And returns the collection of resources that match the given `type`. 

In use, it looks like this:

``` js
import "resources" as resources
import "tfconfig/v2" as tfconfig

s3_bucket_resources = get_resources_by_type(tfconfig.resources, "aws_s3_bucket")
```

That's a _lot_ simpler isn't it? 


## Testing modules

Unfortunately by default there is no out-of-the-box way to perform a `sentinel test` against a module using just the module's `.sentinel` file. 

_However_, we can write our own `test` cases next to each module that we can then validate. This is very important because modules _should_ have tests. They are code that when changed impact numerous policies and break an entire policy set.


To do this, let's create a `resources_test.sentinel` file next to our main `resources.sentinel` file. Inside this test file, we're essentially going to write an extremely basic sentinel policy that performs a couple validations that the data returned back is what we expect.


The first test is to validate that the function returns the correct number and type of resources that we are trying to get. 

``` js
// Validate correct number of s3_resources returned is 2 and types match
s3_resources = resources.get_resources_by_type(tfconfig.resources, "aws_s3_bucket")
s3_resources_exist = rule {
    length(s3_resources) is 2 and 
    validate_type(s3_resources, "aws_s3_bucket")        
} 
```

The second test is the inverse: we want to validate that if we search for a resource that doesn't exist, we get no results. 

``` js
// Validate that the number of non-existent resources is 0
ec2_instances = resources.get_resources_by_type(tfconfig.resources, "aws_instance")
non_existent_resources = rule {
    length(ec2_instances) is 0
}
```

Then we define the main rule which is that both of our rules are true.

``` js 
main = rule {
    s3_resources_exist and 
    non_existent_resources
}
```

Take a look at the directory structure inside `code/modules/resources`. It's basically _identical_ to all the previous tests we've created for our sentinel policies. We have a mocks directory with a simple mock file used in the testing and then a `.hcl` test file which handles importing the module and mock data. 


``` bash
chris.lamendola@chris resources % tree
.
├── resources.sentinel
├── resources_test.sentinel
└── test
    └── resources_test
        ├── mocks
        │   └── resources_tfconfig.sentinel
        └── resources_test.hcl

4 directories, 4 files
```

Now running a `sentinel test` in the module's directory uses the `resources_test.sentinel` to actually validate the module!

``` js
chris.lamendola@chris resources % sentinel test --verbose
? - resources.sentinel [no test files]
PASS - resources_test.sentinel
  PASS - test/resources_test/resources_test.hcl

    trace:
      resources_test.sentinel:30:1 - Rule "main"
        Value:
          true

      resources_test.sentinel:25:1 - Rule "non_existent_resources"
        Value:
          true

      resources_test.sentinel:18:1 - Rule "s3_resources_exist"
        Value:
          true
2 tests completed in 4.830916ms
```