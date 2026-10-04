-- Day 19: query CloudTrail logs in S3 with Athena.
-- Replace <bucket> and <account-id>. Partition projection avoids MSCK REPAIR.
CREATE EXTERNAL TABLE IF NOT EXISTS aws30_cloudtrail (
  eventversion STRING,
  useridentity STRUCT<type: STRING, principalid: STRING, arn: STRING, accountid: STRING, username: STRING>,
  eventtime STRING,
  eventsource STRING,
  eventname STRING,
  awsregion STRING,
  sourceipaddress STRING,
  useragent STRING,
  errorcode STRING,
  errormessage STRING,
  requestparameters STRING,
  responseelements STRING,
  readonly STRING
)
PARTITIONED BY (region STRING, day STRING)
ROW FORMAT SERDE 'org.apache.hive.hcatalog.data.JsonSerDe'
STORED AS INPUTFORMAT 'com.amazon.emr.cloudtrail.CloudTrailInputFormat'
OUTPUTFORMAT 'org.apache.hadoop.hive.ql.io.HiveIgnoreKeyTextOutputFormat'
LOCATION 's3://<bucket>/cloudtrail/AWSLogs/<account-id>/CloudTrail/'
TBLPROPERTIES (
  'projection.enabled' = 'true',
  'projection.region.type' = 'enum',
  'projection.region.values' = 'us-east-1,us-west-2,eu-west-1,ap-south-1',
  'projection.day.type' = 'date',
  'projection.day.range' = '2026/01/01,NOW',
  'projection.day.format' = 'yyyy/MM/dd',
  'projection.day.interval' = '1',
  'projection.day.interval.unit' = 'DAYS',
  'storage.location.template' = 's3://<bucket>/cloudtrail/AWSLogs/<account-id>/CloudTrail/${region}/${day}'
);

-- Failed API calls in the last 7 days: often missing permissions or probing.
SELECT eventtime, useridentity.arn, eventsource, eventname, errorcode
FROM aws30_cloudtrail
WHERE day >= date_format(current_date - interval '7' day, '%Y/%m/%d')
  AND errorcode IN ('AccessDenied', 'UnauthorizedOperation', 'Client.UnauthorizedOperation')
ORDER BY eventtime DESC
LIMIT 50;

-- Top write actions by identity.
SELECT useridentity.arn, eventname, count(*) AS calls
FROM aws30_cloudtrail
WHERE readonly = 'false'
  AND day >= date_format(current_date - interval '7' day, '%Y/%m/%d')
GROUP BY 1, 2
ORDER BY calls DESC
LIMIT 20;
