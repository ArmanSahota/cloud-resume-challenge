
import os
import time
import boto3

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table(os.environ["CONNECTIONS_TABLE"])

CONNECTION_TTL = int(os.environ.get("CONNECTION_TTL", "7200"))


def lambda_handler(event, context):
    connection_id = event["requestContext"]["connectionId"]

    expires_at = int(time.time()) + CONNECTION_TTL

    table.put_item(
        Item={
            "connectionId": connection_id,
            "expiresAt": expires_at,
            "ready": False
        }
    )

    print(f"Connection registered: {connection_id}")

    return {
        "statusCode": 200,
        "body": "Connected"
    }
