# Cost Estimator Module - Error Analysis

## Potential Error Sources

### 1. **Empty `var.container_apps` Variable** ⚠️

**Location:** `main.tf` line 22-30

**Issue:**
```hcl
container_apps_config = {
  for k, v in var.container_apps : k => {
    vcpu            = try(tonumber(v.cpu), 1.0)
    memory_gb       = try(tonumber(replace(v.memory, "Gi", "")), 2)
    min_replicas    = try(v.min_replicas, 2)
    max_replicas    = try(v.max_replicas, 10)
    monthly_requests = 1000000
  }
}
```

**Problem:**
- If `var.container_apps` is empty (`{}`) or not defined, the `for` expression creates an empty map
- This is **NOT an error** - Terraform handles empty maps fine
- However, if you're using `deployment_type = "hybrid"` or `"container_apps"`, the cost calculation will show $0 for Container Apps

**Solution:**
The code is actually safe because:
- `var.container_apps` has a default value of `{}` in `variables.tf`
- Empty `for` expressions return empty maps, which is valid
- The cost estimator module handles empty maps correctly

---

### 2. **Module Execution Order** ⚠️

**Location:** `main.tf` line 8-49

**Issue:**
The cost estimator module is defined **before** other modules/resources:
```hcl
module "cost_estimator" {
  # ... defined at line 8
}

# But these are defined later:
module "vnet" { ... }        # line 861
module "aks" { ... }         # line 842
module "container_apps" { ... }  # commented out
```

**Problem:**
- The cost estimator doesn't actually depend on resources being created
- It only uses **variables** and **configuration values**
- This is **NOT an error** - Terraform modules can reference variables before resources exist

**Why it works:**
- Cost estimation is a **calculation**, not a resource creation
- It uses `var.container_apps` (configuration), not `module.container_apps` (resource)
- No dependency issues

---

### 3. **Type Conversion Errors** ⚠️

**Location:** `main.tf` line 24-25

**Issue:**
```hcl
vcpu      = try(tonumber(v.cpu), 1.0)
memory_gb = try(tonumber(replace(v.memory, "Gi", "")), 2)
```

**Potential Problems:**

#### Problem A: `v.cpu` is a string, not a number
- If `v.cpu = "1.0"` (string), `tonumber()` works ✅
- If `v.cpu = 1.0` (number), `tonumber()` still works ✅
- If `v.cpu = null`, `try()` returns `1.0` ✅

#### Problem B: `v.memory` format
- If `v.memory = "2Gi"`, `replace("2Gi", "Gi", "")` = `"2"` ✅
- If `v.memory = "2"`, `replace("2", "Gi", "")` = `"2"` ✅
- If `v.memory = null`, `replace()` will error ❌

**Actual Error Scenario:**
```hcl
# If container_apps is defined like this:
container_apps = {
  auth-service = {
    name = "auth-service"
    # cpu and memory are missing or null
  }
}
```

**Error Message:**
```
Error: Invalid function argument
  on main.tf line 25, in module "cost_estimator":
  25: memory_gb = try(tonumber(replace(v.memory, "Gi", "")), 2)
    |----------------
    | v.memory is null
```

**Solution:**
```hcl
memory_gb = try(tonumber(replace(try(v.memory, "2Gi"), "Gi", "")), 2)
```

---

### 4. **Missing Required Variables** ⚠️

**Location:** `main.tf` line 8-49

**Issue:**
The cost estimator module requires these variables to be set:
- `var.location` ✅ (defined)
- `var.container_apps` ⚠️ (might be empty)

**If `var.container_apps` is not set in `terraform.tfvars`:**
- Uses default `{}` from `variables.tf` ✅
- Creates empty `container_apps_config = {}` ✅
- Cost calculation shows $0 for Container Apps ✅
- **No error, but might be unexpected**

---

### 5. **Circular Dependency (Not an Issue Here)** ✅

**Location:** N/A

**Why it's not a problem:**
- Cost estimator uses **variables**, not **resource outputs**
- No circular dependencies exist
- All dependencies are one-way (cost estimator → variables)

---

## Most Likely Error Scenarios

### Scenario 1: Missing `memory` field in `container_apps`

**Error:**
```
Error: Invalid function argument
  on main.tf line 25, in module "cost_estimator":
  25: memory_gb = try(tonumber(replace(v.memory, "Gi", "")), 2)
    |----------------
    | v.memory is null
```

**Cause:**
```hcl
container_apps = {
  auth-service = {
    name = "auth-service"
    # memory field is missing
  }
}
```

**Fix:**
```hcl
# In main.tf line 25, change to:
memory_gb = try(tonumber(replace(try(v.memory, "2Gi"), "Gi", "")), 2)
```

---

### Scenario 2: Invalid `cpu` value

**Error:**
```
Error: Invalid value for input variable
  The variable "container_apps" has an invalid value
```

**Cause:**
```hcl
container_apps = {
  auth-service = {
    cpu = "invalid"  # Not a number
  }
}
```

**Fix:**
Ensure `cpu` is a valid number string: `"0.5"`, `"1.0"`, `"2.0"`, etc.

---

### Scenario 3: Empty `var.container_apps` with `deployment_type = "container_apps"`

**Not an error, but unexpected behavior:**
- If `deployment_type = "container_apps"` but `var.container_apps = {}`
- Cost will show $0 for Container Apps compute
- Only infrastructure costs will be calculated

**Fix:**
Either:
1. Set `deployment_type = "aks"` if not using Container Apps
2. Or define `container_apps` in `terraform.tfvars`

---

## Recommended Fixes

### Fix 1: Handle null/missing values safely

**Current code (line 24-25):**
```hcl
vcpu      = try(tonumber(v.cpu), 1.0)
memory_gb = try(tonumber(replace(v.memory, "Gi", "")), 2)
```

**Improved code:**
```hcl
vcpu      = try(tonumber(try(v.cpu, "1.0")), 1.0)
memory_gb = try(tonumber(replace(try(v.memory, "2Gi"), "Gi", "")), 2)
```

### Fix 2: Add validation

**In `variables.tf`:**
```hcl
variable "container_apps" {
  # ... existing code ...
  validation {
    condition = alltrue([
      for k, v in var.container_apps : 
        try(v.cpu, null) != null && try(v.memory, null) != null
    ])
    error_message = "Each container app must have 'cpu' and 'memory' defined."
  }
}
```

---

## How to Debug

1. **Check if `var.container_apps` is defined:**
   ```bash
   terraform console
   > var.container_apps
   ```

2. **Validate the cost estimator module:**
   ```bash
   terraform validate
   ```

3. **Check for type errors:**
   ```bash
   terraform plan
   ```

4. **View the actual error:**
   - Run `terraform plan` or `terraform apply`
   - The error message will show the exact line and issue

---

## Summary

**Most Common Error:**
- Missing `memory` or `cpu` fields in `container_apps` definition
- Causes: `replace()` function receiving `null` value

**Fix:**
- Wrap `v.memory` and `v.cpu` in `try()` before using in functions
- Or ensure all required fields are defined in `terraform.tfvars`

**The code is mostly safe**, but the `replace()` function on line 25 could fail if `v.memory` is `null`.


