# Sentinel Cheatsheet

# Overview

This document serves as a cheatsheet of common sentinel operations and how they are used practically.  


Throughout, there will be isntances where there are more efficient ways to perform many of the actions. The intent is to provide examples that are easy to read and understand, not min/max efficacy. 


## `filter`

Used to get a subset of a collection where each item returns `true` for a boolean expression. 

Note that since the expression can only be a boolean, any complex logic has to be either moved to a function or the `collection.filter` or `collection.reject` operations should be used. 

``` js
all_s3_buckets = {
    "aws_s3_bucket.yes": {
        "address":        "aws_s3_bucket.yes",
        ...
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "yes",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "object_lock_enabled":  true
        },
    },
    "aws_s3_bucket.no": {
        "address":        "aws_s3_bucket.no",
        ...
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "no",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "object_lock_enabled":  false,
        },
    },       
}


lock_enabled_s3_buckets = filter all_s3_buckets as _, res {
    res.values.object_lock_enabled is true
} 
```

The resulting `lock_enabled_s3_buckets` variable would contain the following: 

``` js
    "aws_s3_bucket.yes": {
        "address":        "aws_s3_bucket.yes",
        ...
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "yes",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "object_lock_enabled":  true
        },
    },
```


## `collection.reject` and `collection.filter`

Similar to `filter` but uses a predicate function to give more flexibility in determining how elements in the collection are evaluated.

These two operations are basically identical except for the fact that `reject` returns any items that return `false` whereas `filter` returns items that return `true`.

Often times, using `collection.filter` or `collection.reject` are much more readable than incredibly complex bool chaining with `filter`. 



``` js
import "collection" as collection

all_s3_buckets = {
    "aws_s3_bucket.yes": {
        "address":        "aws_s3_bucket.yes",
        ...
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "yes",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "object_lock_enabled":  true
        },
    },
    "aws_s3_bucket.no": {
        "address":        "aws_s3_bucket.no",
        ...
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "no",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "object_lock_enabled":  false,
        },
    },       
}


lock_enabled_s3_buckets = collection.reject(
    all_s3_buckets,
    func(res){
        if res.values.region contains "east" {
            
        }
    }
)
```


## `any` and `all`

Used to evaluate whether any or all items in a collection satisfy a boolean expression.

`all` returns `true` only if every item in the collection satisfies the condition. `any` returns `true` if at least one item satisfies the condition.

These are particularly useful for validating that resources meet policy requirements across a collection.

### `any`
```js
all_security_groups = {
    "aws_security_group.web": {
        "address": "aws_security_group.web",
        "values": {
            "name": "web",
            "vpc_id": "vpc-12345",
            "ingress": [
                {
                    "from_port": 443, 
                    "to_port": 443, 
                    "protocol": "tcp", 
                    "cidr_blocks": ["0.0.0.0/0"]
                },
            ],
        },
    },
    "aws_security_group.db": {
        "address": "aws_security_group.db",
        "values": {
            "name": "db",
            "vpc_id": "vpc-12345",
            "ingress": [
                {
                    "from_port": 5432, 
                    "to_port": 5432, 
                    "protocol": "tcp", 
                    "cidr_blocks": ["10.0.0.0/8"]
                },
            ],
        },
    },
    "aws_security_group.app": {
        "address": "aws_security_group.app",
        "values": {
            "name": "app",
            "vpc_id": "vpc-67890",
            "ingress": [
                {
                    "from_port": 8080, 
                    "to_port": 8080, 
                    "protocol": "tcp", 
                    "cidr_blocks": ["10.0.0.0/8"]
                },
            ],
        },
    },
}

// Check if any security group allows public internet access (0.0.0.0/0)

violations = collection.filter(
    all_security_groups,
    func(sg){

    	ingress_rules = maps.get(sg, "values.ingress", [])

    	has_ingress_rule = any ingress_rules as r {
        	r.cidr_blocks contains "10.0.0.0/0"
    	}
        
    	return has_ingress_rule 
    },
)
```


### `all`
```js

all_security_groups = {
    "aws_security_group.web": {
        "address": "aws_security_group.web",
        "values": {
            "name": "web",
            "vpc_id": "vpc-12345",
            "ingress": [
                {
                    "from_port": 443, 
                    "to_port": 443, 
                    "protocol": "tcp", 
                    "cidr_blocks": ["0.0.0.0/0"],
                },
            ],
        },
    },
    "aws_security_group.db": {
        "address": "aws_security_group.db",
        "values": {
            "name": "db",
            "vpc_id": "vpc-12345",
            "ingress": [
                {
                    "from_port": 5432, 
                    "to_port": 5432, 
                    "protocol": "tcp", 
                    "cidr_blocks": ["10.0.0.0/8"],
                },
            ],
        },
    },
    "aws_security_group.app": {
        "address": "aws_security_group.app",
        "values": {
            "name": "app",
            "vpc_id": "vpc-67890",
            "ingress": [
                {
                    "from_port": 8080, 
                    "to_port": 8080, 
                    "protocol": "tcp", 
                    "cidr_blocks": ["10.0.0.0/8"],
                },
                {
                    "from_port": 8080, 
                    "to_port": 8080, 
                    "protocol": "tcp", 
                    "cidr_blocks": ["10.0.0.0/8"],
                },
            ],
        },
    },
}


// Ensure all ingress_rules have protocol set to "tcp"

violations = collection.reject(
    all_security_groups,
    func(sg){

        ingress_rules = maps.get(sg, "values.ingress", [])
        
        contains_tcp = all ingress_rules as r {
            r.protocol is "tcp"
        }
      
      	return contains_tcp
    },
)

```


## `json.unmarshal(obj)`

Converts a JSON string into a Sentinel object (map or list) that can be inspected and evaluated.

Very helpful when parsing json data such as IAM policies. 

```js
import "json"
import "collection" as collection
import "collection/maps" as maps

all_iam_policies = {
    "aws_iam_policy.admin": {
        "address": "aws_iam_policy.admin",
        "type": "aws_iam_policy",
        "values": {
            "name": "admin-policy",
            "policy": "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"*\",\"Resource\":\"*\"}]}",
        },
    },
    "aws_iam_policy.readonly": {
        "address": "aws_iam_policy.readonly",
        "type": "aws_iam_policy",
        "values": {
            "name": "readonly-policy",
            "policy": "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":[\"s3:GetObject\",\"s3:ListBucket\"],\"Resource\":\"arn:aws:s3:::my-bucket/*\"}]}",
        },
    },
}

// Find policies that allow all actions (*) on all resources (*)
violations = collection.filter(
    all_iam_policies,
    func(policy) {
        policy_json = maps.get(policy, "values.policy", "{}")
        policy_doc = json.unmarshal(policy_json)
        
        statements = maps.get(policy_doc, "Statement", [])
      
        has_wildcard = any statements as stmt {
            stmt.Action is "*" and
            stmt.Resource is "*"
        }

        return has_wildcard
    },
)

main = rule {
    length(violations) < 1
}
// Result: This rule would fail because aws_iam_policy.admin 
// allows Action: "*" on Resource: "*"
```

## `contains`

Used for checking if a value is in a list.

Returns a bool. 

```js
[1, 2, 3] contains 2            // true
[1, 2, 3] contains "value"      // false
```

## `matches` vs `is`

`matches` can check for a substring. It can also do regex. 

```js
"test" matches "e"            // true
"test" matches "^e"           // false
```

`is` is essentially `equals`.

```js
"test" is "test"             // true
"test" is "no"               // false
```

## `maps.get`

Retreives a value from a map while allowing a default value if none is found at the address provided.

Useful when a resource may not have a field set to a value by default or could be set to null and you want to do a comparison against it.  

```js
import "collection/maps" as maps
import "strings" as strings

all_s3_buckets = {
    "aws_s3_bucket.yes": {
        "address":        "aws_s3_bucket.yes",
        ...
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "yes",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "object_lock_enabled":  true,
            "some_key":             null,
        },
    },
    "aws_s3_bucket.no": {
        "address":        "aws_s3_bucket.no",
        ...
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "no",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "some_key":             "another_value",
            "object_lock_enabled":  false,
        },
    },       
}

// Reject any resource where "some_key" doesn't begin with "another_" and add it to the violations collection.
violations = collections.reject(
    all_s3_buckets, 
    func(res){
        key_set = maps.get(res, "values.some_key", "")
        if strings.has_prefix(key_set, "another_") {
            return true
        }

        return false
    }
)
```

## `length`

The length of a collection or string. 

Useful for failing early before more complex logic where you know that a list should not be empty or have a specific number of values. It can also result in more readable code (albeit sometimes longer) than alternatives. 

```js
import "collection" as collection
import "collection/maps" as maps

s3_buckets = {
    "aws_s3_bucket.yes": {
        "address":        "aws_s3_bucket.yes",
        ...
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "yes",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "object_lock_enabled":  true,
            "some_key":             ["value1", "value2"],
        },
    },      
    "aws_s3_bucket.no": {
        "address":        "aws_s3_bucket.no",
        "type":           "aws_s3_bucket",
        "values": {
            "bucket":               "no",
            "force_destroy":        false,
            "region":               "us-east-1",
            "tags":                 null,
            "timeouts":             null,
            "object_lock_enabled":  true,
        },
    },
}


violations = collection.reject(
    s3_buckets,
    func(res){
        some_keys = maps.get(res, "values.some_key", [])

      	if length(some_keys) < 1 {
            return false
        }
      	
     	return some_keys contains "value1"
    },
)

main = rule {
    length(violations) < 1
}
```

