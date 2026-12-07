export AWS_PAGER=""
BUCKET=pizza.dp453.click
DIST_ID=E25VERYLK06G5Q
ZONE_ID=Z0553700292BGR8IDX0BE
POLICY_ARN=$(aws iam list-attached-role-policies --role-name github-ci \
  --query 'AttachedPolicies[0].PolicyArn' --output text)

run() { name=$1; shift; "$@" --output json 2>/dev/null | jq --arg k "$name" '{($k): .}' || echo "{\"$name\": null}"; }

{
  run s3_public_access   aws s3api get-public-access-block --bucket $BUCKET
  run s3_bucket_policy   aws s3api get-bucket-policy --bucket $BUCKET
  run cloudfront         aws cloudfront get-distribution-config --id $DIST_ID
  run acm_certs          aws acm list-certificates --region us-east-1
  run route53_zones      aws route53 list-hosted-zones
  run route53_records    aws route53 list-resource-record-sets --hosted-zone-id $ZONE_ID
  run iam_role           aws iam get-role --role-name github-ci
  run iam_role_policies  aws iam list-attached-role-policies --role-name github-ci
  run iam_policy_doc     aws iam get-policy-version --policy-arn $POLICY_ARN --version-id v1
  run iam_oidc           aws iam list-open-id-connect-providers
  run ecr                aws ecr describe-repositories
  run ecs_service        aws ecs describe-services --cluster jwt-pizza-service --services jwt-pizza-service
  run ecs_taskdef        aws ecs describe-task-definition --task-definition jwt-pizza-service
  run elb                aws elbv2 describe-load-balancers
  run target_groups      aws elbv2 describe-target-groups
  run rds                aws rds describe-db-instances
} | jq -s 'add
  | (.ecs_taskdef.taskDefinition.containerDefinitions[]?.environment[]?.value) = "REDACTED"' \
  | sed -E 's/[0-9]{12}/ACCOUNT_ID/g' > AWSConfig.json