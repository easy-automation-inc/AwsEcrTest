const express = require("express");

const app = express();
const port = process.env.PORT || 8080;

app.get("/HelloWorld", (req, res) => {
  res.send("Hello World, Change 2 - Auto Deploy Success!");
});

app.listen(port, () => {
  console.log(`Server running on port ${port}`);
});
