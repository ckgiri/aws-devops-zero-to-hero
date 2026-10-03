#!/usr/bin/env bash
# Answers common audit questions from the last 90 days of CloudTrail event history.
set -euo pipefail

echo "== Who launched or terminated instances?"
for name in RunInstances TerminateInstances; do
  aws cloudtrail lookup-events --max-results 10 \
    --lookup-attributes "AttributeKey=EventName,AttributeValue=${name}" \
    --query 'Events[].{time:EventTime,user:Username,event:EventName}' --output table
done

echo "== Who changed security groups?"
aws cloudtrail lookup-events --max-results 10 \
  --lookup-attributes AttributeKey=EventName,AttributeValue=AuthorizeSecurityGroupIngress \
  --query 'Events[].{time:EventTime,user:Username}' --output table

echo "== Console sign-ins"
aws cloudtrail lookup-events --max-results 10 \
  --lookup-attributes AttributeKey=EventName,AttributeValue=ConsoleLogin \
  --query 'Events[].{time:EventTime,user:Username}' --output table

echo "== Non-compliant resources from AWS Config"
for rule in aws30-s3-no-public-read aws30-restricted-ssh aws30-encrypted-volumes aws30-ec2-imdsv2; do
  aws configservice get-compliance-details-by-config-rule --config-rule-name "$rule" \
    --compliance-types NON_COMPLIANT \
    --query "EvaluationResults[].{rule:'${rule}',resource:EvaluationResultIdentifier.EvaluationResultQualifier.ResourceId}" \
    --output table
done
