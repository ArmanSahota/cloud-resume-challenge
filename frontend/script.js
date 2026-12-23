
// AWS API Gateway WebSocket endpoint

const WEBSOCKET_URL =
    "wss://fzjomrzhgk.execute-api.us-west-2.amazonaws.com/prod/";


// HTML elements

const counter = document.getElementById("visitor-count");
const activeCounter = document.getElementById("active-count");
const connectionStatus = document.getElementById("connection-status");
const dot = document.querySelector(".connection .dot");


// WebSocket state

let socket;
let pageViewSent = sessionStorage.getItem("pageViewSent") === "true";
let latestCount = -1;
let latestTimestamp = -1;
let reconnectDelay = 1000;


// Update the connection status indicator

function updateStatus(message, color) {
    connectionStatus.textContent = message;

    if (dot) {
        dot.style.backgroundColor = color;
    }
}


// Establish WebSocket connection

function connect() {

    updateStatus("Connecting...", "#eab308");

    socket = new WebSocket(WEBSOCKET_URL);


    // Connection successfully established

    socket.onopen = () => {

        updateStatus("Live connection", "#22c55e");

        reconnectDelay = 1000;

        // Register one page view per browser tab session

        if (!pageViewSent) {

            socket.send(JSON.stringify({
                action: "visit"
            }));

            pageViewSent = true;
            sessionStorage.setItem("pageViewSent", "true");

        } else {

            // Reconnecting should not increase page views

            socket.send(JSON.stringify({
                action: "getCount"
            }));
        }
    };


    // Receive messages from API Gateway

    socket.onmessage = (event) => {

        try {

            const data = JSON.parse(event.data);

            if (data.type !== "visitorCount") {
                return;
            }


            // Total page views should not decrease

            if (
                Number.isSafeInteger(data.count) &&
                data.count >= 0 &&
                data.count >= latestCount
            ) {

                latestCount = data.count;

                counter.textContent =
                    data.count.toLocaleString();
            }


            // Active connections can increase or decrease

            if (
                Number.isSafeInteger(data.activeConnections) &&
                data.activeConnections >= 0 &&
                Number.isSafeInteger(data.timestamp) &&
                data.timestamp >= latestTimestamp
            ) {

                latestTimestamp = data.timestamp;

                activeCounter.textContent =
                    data.activeConnections.toLocaleString();
            }

        } catch (error) {

            console.error(
                "Invalid WebSocket message:",
                error
            );
        }
    };


    // Handle WebSocket errors

    socket.onerror = (error) => {

        console.error("WebSocket error:", error);

        updateStatus("Connection error", "#ef4444");
    };


    // Automatically reconnect when disconnected

    socket.onclose = () => {

        updateStatus("Reconnecting...", "#eab308");

        activeCounter.textContent = "—";


        // Add random jitter to the reconnect delay

        const delay =
            reconnectDelay + Math.random() * 500;


        // Attempt to reconnect

        setTimeout(connect, delay);


        // Exponential backoff, capped at 30 seconds

        reconnectDelay = Math.min(
            reconnectDelay * 2,
            30000
        );
    };
}


// Initialize WebSocket connection when the page loads

if (typeof location !== "undefined" && (location.protocol === "file:" || ["localhost", "127.0.0.1", "[::1]"].includes(location.hostname))) {
    updateStatus("Local preview", "#94a3b8");
} else {
    connect();
}
