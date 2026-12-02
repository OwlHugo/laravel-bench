package routes

import (
	laravel "go.laravel.com"
	"go.laravel.com/config"
	"go.laravel.com/routing"
	"go.laravel.com/web"

	"app/handlers/posts"
)

func API(route *routing.Router, cfg *config.Config) {
	route.Get("/version", version)
	route.Get("/posts", posts.Index)
	route.Post("/posts", posts.Store)
	route.Get("/posts/{post}", posts.Show)
	route.Put("/posts/{post}", posts.Update)
	route.Delete("/posts/{post}", posts.Destroy)
}

func version(*web.Request) *web.Response {
	return web.JSON(map[string]string{"laravel": laravel.Version})
}
