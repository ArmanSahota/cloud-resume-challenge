
def test_connection_removal(load_lambda, tables):

    connect = load_lambda("connect")
    disconnect = load_lambda("disconnect")

    event = {
        "requestContext": {
            "connectionId": "test-connection-1"
        }
    }

    connect.lambda_handler(event, None)

    response = disconnect.lambda_handler(event, None)

    assert response["statusCode"] == 200

    result = tables["connections"].get_item(
        Key={
            "connectionId": "test-connection-1"
        }
    )

    assert "Item" not in result


def test_missing_connection(load_lambda, tables):

    disconnect = load_lambda("disconnect")

    event = {
        "requestContext": {
            "connectionId": "nonexistent-connection"
        }
    }

    response = disconnect.lambda_handler(event, None)

    assert response["statusCode"] == 200
