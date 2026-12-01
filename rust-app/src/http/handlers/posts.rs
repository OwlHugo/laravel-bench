use laravel::model::{create, update};
use laravel::prelude::*;

use crate::models::Post;

#[laravel::input(fills = Post)]
#[validate(anyone)]
pub struct PostInput {
    #[validate(required, max_length(255))]
    pub title: String,
    #[validate(required)]
    pub body: String,
}

pub async fn index() -> laravel::Result<Json<Vec<Post>>> {
    let posts = Post::query().order_by(Post::id.desc()).limit(20).get().await?;
    Ok(Json(posts))
}

pub async fn show(Params(id): Params<i64>) -> laravel::Result<Json<Post>> {
    Ok(Json(Post::find_or_fail(id).await?))
}

pub async fn store(Valid(input): Valid<PostInput>) -> laravel::Result<(StatusCode, Json<Post>)> {
    let post = create!(Post { ..input }).await?;
    Ok((StatusCode::CREATED, Json(post)))
}

pub async fn update(Params(id): Params<i64>, Valid(input): Valid<PostInput>) -> laravel::Result<Json<Post>> {
    let mut post = Post::find_or_fail(id).await?;
    update!(post { title: input.title, body: input.body }).await?;
    Ok(Json(post))
}

pub async fn destroy(Params(id): Params<i64>) -> laravel::Result<StatusCode> {
    Post::find_or_fail(id).await?.delete().await?;
    Ok(StatusCode::NO_CONTENT)
}
