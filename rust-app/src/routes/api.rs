use laravel::prelude::*;
use serde_json::json;

use crate::http::handlers::posts;

pub fn routes(route: &mut Router) {
    route.get("/version", async || Json(json!({ "laravel": laravel::VERSION })));
    route.get("/posts", posts::index);
    route.post("/posts", posts::store);
    route.get("/posts/{id}", posts::show);
    route.put("/posts/{id}", posts::update);
    route.delete("/posts/{id}", posts::destroy);
}
