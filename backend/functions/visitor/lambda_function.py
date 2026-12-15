
import os
import json
import time
import boto3
from botocore.exceptions import ClientError

dynamodb = boto3.resource("dynamodb")
client = boto3.client("dynamodb")

VISITORS_TABLE = os.environ["VISITORS_TABLE"]
CONNECTIONS_TABLE = os.environ["CONNECTIONS_TABLE"]
COUNTER_ID = os.environ.get("COUNTER_ID", "resume")

table = dynamodb.Table(VISITORS_TABLE)
connections_table = dynamodb.Table(CONNECTIONS_TABLE)


def mark_connection_ready(connection_id):
    try:
        connections_table.update_item(
            Key={"connectionId": connection_id},
            UpdateExpression="SET #ready = :true",
            ConditionExpression=(
                "attribute_exists(connectionId) AND "
                "expiresAt > :now AND "
                "(attribute_not_exists(#ready) OR "
                "#ready = :false)"
            ),
            ExpressionAttributeNames={
                "#ready": "ready"
            },
            ExpressionAttributeValues={
                ":true": True,
                ":false": False,
                ":now": int(time.time())
            }
        )

    except ClientError as error:
        if (
            error.response["Error"]["Code"]
            != "ConditionalCheckFailedException"
        ):
            raise


def increment_count(connection_id):
    try:
        client.transact_write_items(
            TransactItems=[
                {
                    "Update": {
                        "TableName": CONNECTIONS_TABLE,
                        "Key": {
                            "connectionId": {
                                "S": connection_id
                            }
                        },
                        "UpdateExpression": (
                            "SET #counted = :true, "
                            "#ready = :true"
                        ),
                        "ConditionExpression": (
                            "attribute_exists(connectionId) AND "
                            "expiresAt > :now AND "
                            "(attribute_not_exists(#counted) OR "
                            "#counted = :false)"
                        ),
                        "ExpressionAttributeNames": {
                            "#counted": "counted",
                            "#ready": "ready"
                        },
                        "ExpressionAttributeValues": {
                            ":true": {"BOOL": True},
                            ":false": {"BOOL": False},
                            ":now": {
                                "N": str(int(time.time()))
                            }
                        }
                    }
                },
                {
                    "Update": {
                        "TableName": VISITORS_TABLE,
                        "Key": {
                            "id": {"S": COUNTER_ID}
                        },
                        "UpdateExpression": (
                            "ADD #count :increment"
                        ),
                        "ExpressionAttributeNames": {
                            "#count": "count"
                        },
                        "ExpressionAttributeValues": {
                            ":increment": {"N": "1"}
                        }
                    }
                }
            ]
        )

        print(f"Page view registered: {connection_id}")

    except ClientError as error:
        reasons = error.response.get(
            "CancellationReasons", []
        )

        if (
            error.response["Error"]["Code"]
            == "TransactionCanceledException"
            and reasons
            and reasons[0].get("Code")
            == "ConditionalCheckFailed"
        ):
            print(
                f"Duplicate or invalid visit ignored: "
                f"{connection_id}"
            )
        else:
            raise

    return get_count()


def get_count():
    response = table.get_item(
        Key={"id": COUNTER_ID},
        ConsistentRead=True
    )

    return int(
        response.get("Item", {}).get("count", 0)
    )


def lambda_handler(event, context):
    request_context = event["requestContext"]
    route = request_context["routeKey"]
    connection_id = request_context["connectionId"]

    if route == "visit":
        count = increment_count(connection_id)

    elif route == "getCount":
        mark_connection_ready(connection_id)
        count = get_count()

    else:
        return {
            "statusCode": 400,
            "body": json.dumps({
                "error": "Unsupported route"
            })
        }

    print(f"Route: {route}, Visitor count: {count}")

    return {
        "statusCode": 200,
        "body": json.dumps({
            "type": "visitorCount",
            "count": count
        })
    }
