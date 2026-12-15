
import time


def test_connection_registration(load_lambda, tables):

    connect = load_lambda("connect")

    event = {
        "requestContext": {
            "connectionId": "test-connection-1"
        }
    }

    response = connect.lambda_handler(event, None)

    assert response["statusCode"] == 200

    item = tables["connections"].get_item(
        Key={
            "connectionId": "test-connection-1"
        }
    )["Item"]

    assert item["connectionId"] == "test-connection-1"
    assert item["ready"] is False


def test_connection_expiration(load_lambda, tables):

    connect = load_lambda("connect")

    before = int(time.time())

    event = {
        "requestContext": {
            "connectionId": "test-connection-2"
        }
    }

    connect.lambda_handler(event, None)

    after = int(time.time())

    item = tables["connections"].get_item(
        Key={
            "connectionId": "test-connection-2"
        }
    )["Item"]

    assert before + 7200 <= item["expiresAt"] <= after + 7200
