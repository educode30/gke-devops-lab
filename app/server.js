const http = require("http");

const port = process.env.PORT || 8080;
const version = process.env.APP_VERSION || "dev";
const env = process.env.APP_ENV || "local";

http
  .createServer((req, res) => {
    if (req.url === "/healthz") {
      res.writeHead(200);
      return res.end("ok");
    }
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ message: "Desplegado con GitOps", version, env, pod: process.env.HOSTNAME }));
  })
  .listen(port, () => console.log(`listening on ${port}`));
