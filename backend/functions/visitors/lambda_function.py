
import os
import json
import boto3

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table(os.environ["VISITORS_TABLE"])

COUNTER_ID = os.environ.get("COUNTER_ID", "resume")


def increment_count():
    response = table.update_item(
        Key={"id": COUNTER_ID},
        UpdateExpression="ADD #count :increment",
        ExpressionAttributeNames={
            "#count": "count"
        },
        ExpressionAttributeValues={
            ":increment": 1
        },
        ReturnValues="UPDATED_NEW"
    )

    return int(response["Attributes"]["count"])


def get_count():
    response = table.get_item(
        Key={"id": COUNTER_ID},
        ConsistentRead=True
    )

    return int(response.get("Item", {}).get("count", 0))


def lambda_handler(event, context):
    route = event["requestContext"]["routeKey"]

    if route == "visit":
        count = increment_count()

    elif route == "getCount":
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
