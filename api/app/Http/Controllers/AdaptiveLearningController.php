<?php

namespace App\Http\Controllers;

use App\Services\AdaptiveLearning;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AdaptiveLearningController
{
    public function student(Request $request, AdaptiveLearning $learning)
    {
        $student = DB::table('students')->where('user_id', $request->user()->id)
            ->where('status', 'aktif')->firstOrFail();
        return ['data' => $learning->forStudent($student)];
    }

    public function teacher(Request $request, int $id, AdaptiveLearning $learning)
    {
        $student = DB::table('students as s')->join('classes as c', 'c.id', '=', 's.current_class_id')
            ->where('s.id', $id)->where('c.teacher_id', $request->user()->id)
            ->where('s.status', 'aktif')->firstOrFail(['s.*']);
        return ['data' => $learning->forStudent($student)];
    }
}
