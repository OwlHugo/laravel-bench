<?php
namespace App\Http\Controllers;
use App\Models\Post;
use Illuminate\Http\Request;
class PostController extends Controller
{
    public function index() { return Post::orderByDesc('id')->limit(20)->get(); }
    public function show(Post $post) { return $post; }
    public function store(Request $request)
    {
        $data = $request->validate(['title' => 'required|max:255', 'body' => 'required']);
        return response()->json(Post::create($data), 201);
    }
    public function update(Request $request, Post $post)
    {
        $data = $request->validate(['title' => 'sometimes|required|max:255', 'body' => 'sometimes|required']);
        $post->update($data);
        return $post;
    }
    public function destroy(Post $post) { $post->delete(); return response()->noContent(); }
}
