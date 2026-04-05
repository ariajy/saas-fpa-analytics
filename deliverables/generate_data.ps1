param(
  [string]$OutDir = "C:\Users\yume robo\Documents\FPA Project\deliverables\data"
)

$rng = [System.Random]::new(42)
function Rand([double]$min,[double]$max){ return $min + ($max-$min)*$rng.NextDouble() }
function RandInt([int]$min,[int]$max){ return $rng.Next($min,$max+1) }

# Dates
$start = Get-Date "2024-01-01"
$months = 24
$monthList = @()
for($i=0;$i -lt $months;$i++){ $monthList += $start.AddMonths($i) }

# Dimensions
$segments = @("SMB","Mid-Market","Enterprise")
$regions = @("NA","EMEA","APAC")
$channels = @("Self-Serve","Outbound","Partner")

# Products
$products = @(
  [pscustomobject]@{product_id=1; plan_name="Starter"; price_per_month=49; price_per_user=5; billing_cycle="Monthly"},
  [pscustomobject]@{product_id=2; plan_name="Growth"; price_per_month=199; price_per_user=10; billing_cycle="Monthly"},
  [pscustomobject]@{product_id=3; plan_name="Enterprise"; price_per_month=999; price_per_user=18; billing_cycle="Annual"}
)
$products | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "dim_products.csv")

# Customers
$customerCount = 420
$customers = @()
for($i=1;$i -le $customerCount;$i++){
  $seg = $segments[$(RandInt 0 ($segments.Count-1))]
  $reg = $regions[$(RandInt 0 ($regions.Count-1))]
  $ch = $channels[$(RandInt 0 ($channels.Count-1))]
  $startMonth = $monthList[$(RandInt 0 ($monthList.Count-6))]
  $startDate = (Get-Date $startMonth -Day $(RandInt 1 28))
  $customers += [pscustomobject]@{
    customer_id = $i
    segment = $seg
    region = $reg
    acquisition_channel = $ch
    start_date = $startDate.ToString("yyyy-MM-dd")
    end_date = ""
  }
}
$customers | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "dim_customers.csv")

# Subscriptions
$subs = @()
$subId = 1
foreach($c in $customers){
  # Choose product based on segment
  $p = if($c.segment -eq "Enterprise"){ $products[2] } elseif($c.segment -eq "Mid-Market"){ $products[1] } else { $products[0] }
  $seats = if($c.segment -eq "Enterprise"){ $(RandInt 150 600) } elseif($c.segment -eq "Mid-Market"){ $(RandInt 30 120) } else { $(RandInt 3 25) }
  $mrr = [math]::Round($p.price_per_month + ($p.price_per_user * $seats),2)
  $startDate = Get-Date $c.start_date
  # Churn probability by segment
  $churnProb = if($c.segment -eq "SMB"){ 0.22 } elseif($c.segment -eq "Mid-Market"){ 0.12 } else { 0.06 }
  $endDate = $null
  if($rng.NextDouble() -lt $churnProb){
    $endDate = $startDate.AddMonths($(RandInt 4 20))
    if($endDate -gt $monthList[-1].AddMonths(1).AddDays(-1)) { $endDate = $null }
  }
  $subs += [pscustomobject]@{
    subscription_id = $subId
    customer_id = $c.customer_id
    product_id = $p.product_id
    start_date = $startDate.ToString("yyyy-MM-dd")
    end_date = if($endDate){ $endDate.ToString("yyyy-MM-dd") } else { "" }
    seats = $seats
    monthly_recurring_revenue = $mrr
    is_active = if($endDate){ $false } else { $true }
  }
  $subId++
}
$subs | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "fact_subscriptions.csv")

# Usage (monthly per customer while active)
$usage = @()
foreach($c in $customers){
  $sub = $subs | Where-Object { $_.customer_id -eq $c.customer_id }
  $sDate = Get-Date $sub.start_date
  $eDate = if($sub.end_date -ne ""){ Get-Date $sub.end_date } else { $monthList[-1].AddMonths(1).AddDays(-1) }
  foreach($m in $monthList){
    if($m -ge $sDate -and $m -le $eDate){
      $activeUsers = [math]::Round($sub.seats * (Rand 0.7 0.95))
      $apiCalls = [math]::Round($activeUsers * (Rand 80 140))
      $storage = [math]::Round($activeUsers * (Rand 0.8 1.5),2)
      $usage += [pscustomobject]@{
        customer_id = $c.customer_id
        month = $m.ToString("yyyy-MM-01")
        active_users = $activeUsers
        api_calls = $apiCalls
        storage_gb = $storage
      }
    }
  }
}
$usage | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "fact_usage.csv")

# Sales pipeline
$stages = @("Qualified","Proposal","Negotiation","Closed Won","Closed Lost")
$pipeline = @()
$oppId = 1
foreach($m in $monthList){
  $opps = RandInt 20 60
  for($i=0;$i -lt $opps;$i++){
    $seg = $segments[$(RandInt 0 ($segments.Count-1))]
    $rep = "Rep" + (RandInt 1 12)
    $amount = if($seg -eq "Enterprise"){ $(RandInt 20000 150000) } elseif($seg -eq "Mid-Market"){ $(RandInt 5000 25000) } else { $(RandInt 800 6000) }
    $stageRoll = $rng.NextDouble()
    $stage = if($stageRoll -lt 0.35){"Qualified"} elseif($stageRoll -lt 0.55){"Proposal"} elseif($stageRoll -lt 0.70){"Negotiation"} elseif($stageRoll -lt 0.85){"Closed Won"} else {"Closed Lost"}
    $createDate = $m.AddDays($(RandInt 1 25))
    $closeDate = $createDate.AddDays($(RandInt 10 60))
    $pipeline += [pscustomobject]@{
      opp_id = $oppId
      created_date = $createDate.ToString("yyyy-MM-dd")
      close_date = $closeDate.ToString("yyyy-MM-dd")
      stage = $stage
      amount = $amount
      sales_rep = $rep
      segment = $seg
    }
    $oppId++
  }
}
$pipeline | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "fact_sales_pipeline.csv")

# Headcount and expenses
$departments = @("Sales & Marketing","R&D","G&A","Customer Success")
$headcount = @()
$expenses = @()
foreach($m in $monthList){
  $monthStr = $m.ToString("yyyy-MM-01")
  $monthsSinceStart = (($m.Year - $monthList[0].Year) * 12) + ($m.Month - $monthList[0].Month)
  $baseHC = 65 + $monthsSinceStart * 2
  $hcSales = [math]::Round($baseHC*0.35)
  $hcRD = [math]::Round($baseHC*0.30)
  $hcGA = [math]::Round($baseHC*0.15)
  $hcCS = [math]::Round($baseHC*0.20)
  $deptHC = @{
    "Sales & Marketing"=$hcSales; "R&D"=$hcRD; "G&A"=$hcGA; "Customer Success"=$hcCS
  }
  foreach($d in $departments){
    $hc = $deptHC[$d]
    $avgSalary = if($d -eq "Sales & Marketing"){ $(RandInt 7000 9500) } elseif($d -eq "R&D"){ $(RandInt 8000 11000) } elseif($d -eq "G&A"){ $(RandInt 6500 9000) } else { $(RandInt 6500 9500) }
    $headcount += [pscustomobject]@{
      month = $monthStr
      department = $d
      headcount = $hc
      avg_salary = $avgSalary
    }
    # Opex: salary + non-salary
    $salary = $hc * $avgSalary
    $nonsalary = if($d -eq "Sales & Marketing"){ $(RandInt 40000 90000) } elseif($d -eq "R&D"){ $(RandInt 20000 50000) } elseif($d -eq "G&A"){ $(RandInt 15000 35000) } else { $(RandInt 10000 30000) }
    $expenses += [pscustomobject]@{
      month = $monthStr
      department = $d
      cost_category = "Payroll"
      amount = [math]::Round($salary,2)
    }
    $expenses += [pscustomobject]@{
      month = $monthStr
      department = $d
      cost_category = "Non-Payroll"
      amount = [math]::Round($nonsalary,2)
    }
  }
  # COGS (cloud) based on usage
  $activeUsersMonth = ($usage | Where-Object { $_.month -eq $monthStr } | Measure-Object -Property active_users -Sum).Sum
  $cogs = [math]::Round($activeUsersMonth * (Rand 6.5 8.0),2)
  $expenses += [pscustomobject]@{
    month = $monthStr
    department = "COGS"
    cost_category = "Cloud Hosting"
    amount = $cogs
  }
}
$headcount | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "fact_headcount.csv")
$expenses | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "fact_expenses.csv")

# Actuals: Revenue from subscriptions (MRR) + add-ons from usage
$actuals = @()
foreach($m in $monthList){
  $monthStr = $m.ToString("yyyy-MM-01")
  $mrr = ($subs | Where-Object { (Get-Date $_.start_date) -le $m -and (($_.end_date -eq "") -or (Get-Date $_.end_date) -ge $m) } | Measure-Object -Property monthly_recurring_revenue -Sum).Sum
  $usageMonth = $usage | Where-Object { $_.month -eq $monthStr }
  $addon = [math]::Round((($usageMonth | Measure-Object -Property api_calls -Sum).Sum) * 0.03,2)
  $revenue = [math]::Round($mrr + $addon,2)
  $cogs = ($expenses | Where-Object { $_.month -eq $monthStr -and $_.department -eq "COGS" } | Measure-Object -Property amount -Sum).Sum
  $opex = ($expenses | Where-Object { $_.month -eq $monthStr -and $_.department -ne "COGS" } | Measure-Object -Property amount -Sum).Sum
  $grossMargin = [math]::Round(($revenue - $cogs),2)
  $operatingIncome = [math]::Round(($grossMargin - $opex),2)
  $actuals += [pscustomobject]@{
    month = $monthStr
    revenue = $revenue
    cogs = $cogs
    opex = $opex
    gross_margin = $grossMargin
    operating_income = $operatingIncome
  }
}
$actuals | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "fact_actuals.csv")

# Budget: 3-8% variance from actuals (smooth)
$budget = @()
foreach($a in $actuals){
  $rev = [math]::Round($a.revenue * (Rand 0.97 1.06),2)
  $cogs = [math]::Round($a.cogs * (Rand 0.96 1.05),2)
  $opex = [math]::Round($a.opex * (Rand 0.95 1.05),2)
  $gm = [math]::Round(($rev - $cogs),2)
  $op = [math]::Round(($gm - $opex),2)
  $budget += [pscustomobject]@{
    month = $a.month
    revenue = $rev
    cogs = $cogs
    opex = $opex
    gross_margin = $gm
    operating_income = $op
  }
}
$budget | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "fact_budget.csv")

