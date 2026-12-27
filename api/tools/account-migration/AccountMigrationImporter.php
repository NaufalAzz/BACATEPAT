<?php

declare(strict_types=1);

namespace Bacatepat\AccountMigration;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use RuntimeException;

final class AccountMigrationImporter
{
    private const ORDER = [
        'users','classes','students','learning_attachments','materials','questions','question_options','material_classes',
        'student_class_memberships','assignments','assignment_students','assignment_questions','diagnostic_tests',
        'diagnostic_test_questions','practice_attempts','diagnostic_attempts','practice_attempt_answers',
        'diagnostic_attempt_answers','practice_answer_options','diagnostic_answer_options','voice_recordings',
        'audio_evaluations','audio_evaluation_revisions','mastery_history','support_followups','recommendations','material_gaps',
        'material_completions','student_consent_events',
    ];
    private const EXTERNAL = ['learning_aspects'];
    private array $ids = [];
    private array $valueMaps = [];
    private array $foreign = [];
    private array $primary = [];
    private array $unique = [];
    private array $generated = [];
    private array $created = [];
    private array $createdFiles = [];

    public function run(array $payload, bool $apply, array $passwords = []): array
    {
        if (($payload['schema_version'] ?? null) !== 1 || !preg_match('/\A[a-f0-9]{64}\z/', $payload['package_id'] ?? '')) {
            throw new RuntimeException('Paket migrasi tidak valid.');
        }
        $ledgerExists = Schema::hasTable('bacatepat_account_migration_imports');
        if ($ledgerExists && DB::table('bacatepat_account_migration_imports')->where('package_id', $payload['package_id'])->exists()) {
            return ['status' => 'already_imported', 'counts' => $payload['source_counts'] ?? []];
        }
        $this->schemaMetadata();
        $this->preflight($payload);
        if (!$apply) return ['status' => 'dry_run_pass', 'counts' => $payload['source_counts'] ?? []];
        if (!$ledgerExists) $this->ensureLedger();
        foreach (['teacher','student'] as $role) {
            $password = (string)($passwords[$role] ?? '');
            if (mb_strlen($password) < 12 || !preg_match('/[A-Z]/', $password) || !preg_match('/[a-z]/', $password) || !preg_match('/\d/', $password)) {
                throw new RuntimeException('Kata sandi akun tujuan harus minimal 12 karakter dan memuat huruf besar, huruf kecil, serta angka.');
            }
        }
        $this->createdFiles=[];
        $this->copyFiles($payload);
        try {
            return DB::transaction(function () use ($payload, $passwords) {
                if (DB::table('bacatepat_account_migration_imports')->where('package_id', $payload['package_id'])->lockForUpdate()->exists()) {
                    return ['status' => 'already_imported', 'counts' => $payload['source_counts'] ?? []];
                }
                $this->ids = $this->valueMaps = $this->created = [];
                $teacherSource = $this->sourceUserId($payload, 'teacher');
                $studentSource = $this->sourceUserId($payload, 'student');
                foreach ($payload['tables']['users'] ?? [] as $row) {
                    $this->importUser($row, $passwords[$row['username'] === 'rina.marlina' ? 'teacher' : 'student']);
                }
                $tables = $payload['tables'] ?? [];
                foreach (self::ORDER as $table) {
                    if ($table === 'users') continue;
                    foreach ($tables[$table] ?? [] as $row) {
                        $this->importRow($table, $row, $payload);
                    }
                }
                $this->resolveDeferredReferences($payload);
                $this->assertSupertonicMetadata($payload);
                $mediaPaths = array_column($this->createdFiles, 'path');
                DB::table('bacatepat_account_migration_imports')->insert([
                    'package_id' => $payload['package_id'],
                    'source_owner' => 'rina.marlina+naufal',
                    'id_map_json' => json_encode($this->ids, JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR),
                    'created_rows_json' => json_encode($this->created, JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR),
                    'media_paths_json' => json_encode($mediaPaths, JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR),
                    'imported_at' => now(),
                ]);
                return ['status' => 'imported', 'counts' => $payload['source_counts'] ?? [], 'new_rows' => count($this->created), 'new_media_files' => count($this->createdFiles)];
            }, 3);
        } catch (\Throwable $e) {
            foreach ($this->createdFiles as $file) @unlink($file['absolute']);
            throw $e;
        }
    }

    private function schemaMetadata(): void
    {
        $db = DB::connection()->getDatabaseName();
        $this->foreign = [];
        $this->primary = [];
        $this->unique = [];
        $this->generated = [];
        foreach (DB::select('SELECT TABLE_NAME,COLUMN_NAME,REFERENCED_TABLE_NAME,REFERENCED_COLUMN_NAME FROM information_schema.KEY_COLUMN_USAGE WHERE TABLE_SCHEMA=? AND REFERENCED_TABLE_NAME IS NOT NULL', [$db]) as $fk) {
            $this->foreign[$fk->TABLE_NAME][$fk->COLUMN_NAME] = [$fk->REFERENCED_TABLE_NAME, $fk->REFERENCED_COLUMN_NAME];
        }
        foreach (DB::select('SELECT TABLE_NAME,COLUMN_NAME,COLUMN_KEY,EXTRA,IS_NULLABLE FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=? ORDER BY ORDINAL_POSITION', [$db]) as $column) {
            if ($column->COLUMN_KEY === 'PRI') $this->primary[$column->TABLE_NAME][] = $column->COLUMN_NAME;
            $this->unique[$column->TABLE_NAME][$column->COLUMN_NAME] = ['key' => $column->COLUMN_KEY, 'extra' => $column->EXTRA, 'nullable' => $column->IS_NULLABLE === 'YES'];
            if (str_contains(strtolower($column->EXTRA), 'generated')) $this->generated[$column->TABLE_NAME][] = $column->COLUMN_NAME;
        }
        $indexes = DB::select('SELECT TABLE_NAME,INDEX_NAME,COLUMN_NAME,NON_UNIQUE,SEQ_IN_INDEX FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=? ORDER BY TABLE_NAME,INDEX_NAME,SEQ_IN_INDEX', [$db]);
        foreach ($indexes as $index) if ((int)$index->NON_UNIQUE === 0) $this->unique[$index->TABLE_NAME]['indexes'][$index->INDEX_NAME][] = $index->COLUMN_NAME;
    }

    private function preflight(array $payload): void
    {
        $version=(string)DB::selectOne('SELECT VERSION() AS v')->v;
        if(stripos($version,'mariadb')!==false){preg_match('/(\d+\.\d+\.\d+)/',$version,$m);if(!isset($m[1])||version_compare($m[1],'10.2.7','<'))throw new RuntimeException('MariaDB 10.2.7 atau lebih baru diperlukan.');}
        else{preg_match('/\d+\.\d+\.\d+/',$version,$m);if(!isset($m[0])||version_compare($m[0],'8.0.0','<'))throw new RuntimeException('MySQL 8.0 atau lebih baru diperlukan.');}
        if (($payload['accounts']['teacher']['username'] ?? null) !== 'rina.marlina' || ($payload['accounts']['teacher']['role'] ?? null) !== 'guru'
            || ($payload['accounts']['student']['username'] ?? null) !== 'naufal' || ($payload['accounts']['student']['role'] ?? null) !== 'siswa') {
            throw new RuntimeException('Paket hanya boleh memuat akun teacher/student yang telah ditentukan.');
        }
        foreach (['users','classes','students','materials','questions','learning_attachments','assignments','diagnostic_tests'] as $table) {
            if (!Schema::hasTable($table)) throw new RuntimeException("Tabel tujuan tidak tersedia: {$table}.");
            $sourceColumns = array_keys((array)($payload['tables'][$table][0] ?? []));
            foreach ($sourceColumns as $column) if (!Schema::hasColumn($table, $column)) throw new RuntimeException("Kolom tujuan tidak kompatibel: {$table}.{$column}.");
        }
        foreach ($payload['tables'] ?? [] as $table => $rows) {
            if (!Schema::hasTable($table)) throw new RuntimeException("Tabel tujuan tidak tersedia: {$table}.");
            foreach ($rows as $row) foreach (array_keys($row) as $column) if (!Schema::hasColumn($table, $column)) throw new RuntimeException("Kolom tujuan tidak kompatibel: {$table}.{$column}.");
        }
        foreach ($payload['accounts'] as $account) {
            $existing = DB::table('users')->where('username', $account['username'])->first(['id','role']);
            if ($existing && $existing->role !== $account['role']) throw new RuntimeException('Username tujuan sudah digunakan oleh role yang berbeda.');
        }
        foreach ($payload['supertonic']['curriculum_index']['entries'] ?? [] as $entry) {
            foreach (['curriculum_id','text_sha256','material_text_sha256'] as $field) if (!isset($entry[$field])) throw new RuntimeException('Manifest audio Supertonic tidak lengkap.');
        }
        foreach($payload['files']??[] as $file){$bytes=base64_decode($file['data']??'',true);if($bytes===false||strlen($bytes)!==(int)($file['size']??-1)||hash('sha256',$bytes)!==($file['sha256']??''))throw new RuntimeException('Hash atau ukuran media paket tidak cocok.');}
    }

    private function sourceUserId(array $payload, string $kind): int
    {
        $username = $payload['accounts'][$kind]['username'];
        foreach ($payload['tables']['users'] ?? [] as $row) if ($row['username'] === $username) return (int)$row['id'];
        throw new RuntimeException('Akun terpilih hilang dari payload.');
    }

    private function importUser(array $source, string $password): void
    {
        $found = DB::table('users')->where('username', $source['username'])->first();
        $row = ['name' => $source['name'], 'username' => $source['username'], 'role' => $source['role'], 'password_hash' => Hash::make($password)];
        if ($found) {
            if ($found->role !== $source['role']) throw new RuntimeException('Konflik username dan role.');
            DB::table('users')->where('id', $found->id)->update(['password_hash' => $row['password_hash']]);
            $id = $found->id;
        } else {
            $row['status'] = $source['status'] ?? 'active';
            if (!empty($source['email']) && !DB::table('users')->where('email', $source['email'])->exists()) $row['email'] = $source['email'];
            $id = DB::table('users')->insertGetId($row + ['created_at' => now(), 'updated_at' => now()]);
                $this->created[] = ['table' => 'users', 'key' => ['id' => $id]];
        }
        $this->map('users', $source['id'], $id);
    }

    private function importRow(string $table, array $source, array $payload): void
    {
        $insertSource = $source;
        foreach ($this->generated[$table] ?? [] as $column) unset($insertSource[$column]);
        $row = $this->remapRow($table, $insertSource);
        $pk = $this->primary[$table] ?? [];
        $sourceKey = $this->sourceKey($source, $pk);
        if ($table === 'practice_attempts') $row['recommendation_id'] = null;
        if ($table === 'recommendations') $row['completed_by_practice_attempt_id'] = null;

        $duplicate = $this->duplicate($table, $row, $source, $payload);
        if ($duplicate !== null) {
            if (count($pk) === 1) $this->map($table, $source[$pk[0]], $duplicate);
            $this->mapKnownValues($table, $source, $row);
            return;
        }
        if (in_array($table,['learning_attachments','voice_recordings'],true)) $this->persistFile($payload,$table,$source['id']);
        if (isset($row['id']) && isset($this->unique[$table]['id']) && str_contains($this->unique[$table]['id']['extra'], 'auto_increment')) unset($row['id']);
        if ($table === 'learning_attachments') $row['id'] = (string)Str::uuid();
        foreach ($this->filePaths as $key => $newPath) {
            [$fileTable, $fileId, $column] = explode(':', $key, 3);
            if ($fileTable === $table && (string)($source[$pk[0] ?? 'id'] ?? '') === $fileId) $row[$column] = $newPath;
        }
        if ($table === 'users') throw new RuntimeException('Akun pengguna harus diproses terlebih dahulu.');
        if (count($pk) === 1 && isset($row[$pk[0]]) && !str_contains($this->unique[$table][$pk[0]]['extra'] ?? '', 'auto_increment') && !in_array($table, ['learning_attachments'], true)) {
            $row[$pk[0]] = $this->newPrimaryValue($table, $pk[0]);
        }
        if (isset($row['created_at']) && !$row['created_at']) $row['created_at'] = now();
        if (isset($row['updated_at']) && !$row['updated_at']) $row['updated_at'] = now();
        if (count($pk) === 1 && isset($this->unique[$table][$pk[0]]) && str_contains($this->unique[$table][$pk[0]]['extra'], 'auto_increment')) {
            $target = DB::table($table)->insertGetId($row);
        } elseif (isset($row['id'])) {
            $target = $row['id']; DB::table($table)->insert($row);
        } else {
            DB::table($table)->insert($row); $target = null;
        }
        if ($target !== null && count($pk) === 1) $this->map($table, $source[$pk[0]], $target);
        $this->mapKnownValues($table, $source, $row);
        $createdKey = [];
        foreach ($pk as $column) $createdKey[$column] = $target !== null && count($pk) === 1 ? $target : ($row[$column] ?? null);
        if ($createdKey) $this->created[] = ['table' => $table, 'key' => $createdKey];
    }

    private function remapRow(string $table, array $row): array
    {
        $sourceStudentId=$row['student_id']??null;
        foreach ($this->foreign[$table] ?? [] as $column => [$parent,$refColumn]) {
            $value = $row[$column] ?? null;
            if ($value === null || $value === '') continue;
            $mapped = $this->valueMaps[$parent][$refColumn][(string)$value] ?? $this->ids[$parent][(string)$value] ?? null;
            if ($mapped !== null) { $row[$column] = $mapped; continue; }
            if (in_array($parent, self::EXTERNAL, true) && DB::table($parent)->where($refColumn, $value)->exists()) continue;
            if (isset($this->unique[$table][$column]) && $this->unique[$table][$column]['nullable']) {
                $row[$column] = null;
                $this->deferred[$table][] = ['source' => $value, 'column' => $column, 'parent' => $parent, 'ref' => $refColumn];
                continue;
            }
            $available=count($this->ids[$parent]??[]);
            throw new RuntimeException("Referensi tidak dapat dipetakan: {$table}.{$column} (table {$parent}, source {$value}, mapped {$available}).");
        }
        if ($sourceStudentId !== null && isset($this->ids['students'][(string)$sourceStudentId]) && isset($row['active_student_id']) && (string)$row['active_student_id']===(string)$sourceStudentId) {
            $row['active_student_id']=$this->ids['students'][(string)$sourceStudentId];
        }
        foreach (['content_blocks','assessment','snapshot','assessment_snapshot'] as $column) {
            if (isset($row[$column]) && is_string($row[$column])) $row[$column] = $this->rewriteJson($row[$column]);
        }
        return $row;
    }

    private array $deferred = [];

    private function rewriteJson(string $json): string
    {
        $value = json_decode($json, true);
        if (!is_array($value)) return $json;
        $walk = function (&$node, ?string $key = null) use (&$walk): void {
            if (!is_array($node)) return;
            foreach ($node as $k => &$v) {
                if (is_array($v)) { $walk($v, (string)$k); continue; }
                if (is_string($v) && in_array((string)$k, ['lampiran_id','sampul_id','cover_attachment_id','audio_id','attachment_id'], true)) {
                    $v = $this->ids['learning_attachments'][$v] ?? $v;
                }
            }
        };
        $walk($value);
        return json_encode($value, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR);
    }

    private function duplicate(string $table, array $row, array $source, array $payload): mixed
    {
        if ($table === 'students') {
            $sameUser=DB::table('students')->where('user_id', $row['user_id'])->value('id');
            if($sameUser)return $sameUser;
            if(!empty($row['student_number'])&&DB::table('students')->where('student_number',$row['student_number'])->exists())throw new RuntimeException('Nomor induk siswa bertabrakan dengan siswa produksi lain.');
        }
        if ($table === 'classes') return DB::table('classes')->where('teacher_id',$row['teacher_id'])->where('name',$row['name'])->where('grade',$row['grade'])->where('school_year',$row['school_year'])->value('id');
        if ($table === 'materials') {
            $candidate = DB::table('materials')->where('teacher_id',$row['teacher_id'])->where('aspect_code',$row['aspect_code'])->where('level',$row['level'])->where('title',$row['title'])->get();
            foreach ($candidate as $existing) if ($this->same($this->materialSignature((array)$existing), $this->materialSignature($row))) return $existing->id;
        }
        if ($table === 'questions') {
            $candidate = DB::table('questions')->where('teacher_id',$row['teacher_id'])->where('aspect_code',$row['aspect_code'])->where('level',$row['level'])->where('question_type',$row['question_type'])->where('prompt',$row['prompt'])->get();
            foreach ($candidate as $existing) {
                $oldOptions = DB::table('question_options')->where('question_id',$existing->id)->orderBy('position')->get()->map(fn($x)=>(array)$x)->all();
                $sourceOptions = array_values(array_filter($payload['tables']['question_options'] ?? [], fn($x)=>(string)$x['question_id']===(string)$source['id']));
                $expected = $sourceOptions;
                if ($this->same($this->questionSignature((array)$existing,$oldOptions),$this->questionSignature($row,$expected))) return $existing->id;
            }
        }
        if ($table === 'question_options') {
            $match=DB::table('question_options')->where('question_id',$row['question_id'])->where('position',$row['position'])->where('option_text',$row['option_text'])->where('is_correct',$row['is_correct'])->value('id');
            if($match)return $match;
        }
        if ($table === 'learning_attachments') {
            $file = $this->fileFor($payload, $source['id'], 'learning_attachments');
            if ($file) foreach (DB::table($table)->where('teacher_id',$row['teacher_id'])->where('name',$row['name'])->where('mime',$row['mime'])->get() as $old) {
                $existingPath = storage_path('app/private/'.$old->path);
                if (is_file($existingPath) && hash_file('sha256',$existingPath)===$file['sha256']) return $old->id;
            }
        }
        $indexes = $this->unique[$table]['indexes'] ?? [];
        foreach ($indexes as $columns) {
            if (count($columns) === 1 && $columns[0] === 'id' && isset($this->unique[$table]['id']['extra']) && str_contains($this->unique[$table]['id']['extra'],'auto_increment')) continue;
            $query = DB::table($table); $usable = true;
            foreach ($columns as $column) {
                if (!array_key_exists($column,$row) || $row[$column] === null) { $usable=false; break; }
                $query->where($column,$row[$column]);
            }
            if ($usable) {
                $found=$query->first();
                if ($found) return count($this->primary[$table] ?? []) === 1 ? $found->{$this->primary[$table][0]} : true;
            }
        }
        return null;
    }

    private function materialSignature(array $row): array
    {
        $fields=['teacher_id','aspect_code','level','title','content','description','objectives','estimated_minutes','content_blocks','cover_attachment_id','status','ai_generated'];
        return array_intersect_key($row,array_flip($fields));
    }
    private function questionSignature(array $row, array $options): array
    {
        $fields=['teacher_id','material_id','aspect_code','level','question_type','usage_scope','prompt','stimulus_text','target_text','hint','explanation','review_status','assessment'];
        $opts=array_map(fn($o)=>array_intersect_key($o,array_flip(['position','option_text','option_asset_key','is_correct'])), $options);
        return [array_intersect_key($row,array_flip($fields)),$opts];
    }
    private function same(array $a,array $b): bool { return $this->canonical($a)===$this->canonical($b); }
    private function canonical(mixed $v): string { if(is_array($v)){foreach($v as $k=>$x)$v[$k]=is_array($x)?json_decode($this->canonical($x),true):$x;if(!array_is_list($v))ksort($v);}return json_encode($v,JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES|JSON_PRESERVE_ZERO_FRACTION|JSON_THROW_ON_ERROR); }

    private function map(string $table, mixed $source, mixed $target): void { $this->ids[$table][(string)$source]=$target; }
    private function mapKnownValues(string $table,array $source,array $target): void { foreach($source as $column=>$value) if(is_scalar($value)&&isset($target[$column])&&isset($this->foreign[$table][$column])){[$parent,$ref]=$this->foreign[$table][$column];$this->valueMaps[$table][$column][(string)$value]=$target[$column];$this->valueMaps[$parent][$ref][(string)$value]=$target[$column];} }
    private function newPrimaryValue(string $table,string $column): mixed { if($table==='learning_attachments')return (string)Str::uuid();return null; }
    private function sourceKey(array $row,array $pk): string { return implode('|',array_map(fn($c)=>(string)($row[$c]??''),$pk)); }

    private function copyFiles(array $payload): array
    {
        foreach($payload['files']??[] as $file){$bytes=base64_decode($file['data']??'',true);if($bytes===false||hash('sha256',$bytes)!==$file['sha256']||(int)strlen($bytes)!==(int)$file['size'])throw new RuntimeException('Hash atau ukuran media paket tidak cocok.');$ext=pathinfo($file['path'],PATHINFO_EXTENSION);if(!preg_match('/\A[a-zA-Z0-9]{1,8}\z/',$ext))$ext='bin';$rel='account-migrations/'.$payload['package_id'].'/'.$file['type'].'/'.$file['sha256'].'.'.$ext;$this->filePaths[$file['table'].':'.$file['source_id'].':'.$file['column']]=$rel;}
        return [];
    }
    private array $filePaths=[];
    private function fileFor(array $payload,string|int $id,string $table): ?array { foreach($payload['files']??[] as $file)if($file['table']===$table&&(string)$file['source_id']===(string)$id)return $file;return null; }
    private function persistFile(array $payload,string $table,string|int $id): void
    {
        $file=$this->fileFor($payload,$id,$table);if(!$file)return;$rel=$this->filePaths[$table.':'.$id.':'.$file['column']]??null;if(!$rel)throw new RuntimeException('Path file privat tidak dipetakan.');$abs=storage_path('app/private/'.$rel);if(is_file($abs)){if(hash_file('sha256',$abs)!==$file['sha256'])throw new RuntimeException('Konflik file pada direktori privat migrasi.');return;}if(!is_dir(dirname($abs))&&!mkdir(dirname($abs),0700,true)&&!is_dir(dirname($abs)))throw new RuntimeException('Tidak dapat membuat direktori media privat.');$bytes=base64_decode($file['data'],true);if($bytes===false||file_put_contents($abs,$bytes,LOCK_EX)!==strlen($bytes))throw new RuntimeException('Tidak dapat menyimpan media privat.');@chmod($abs,0600);$this->createdFiles[]=['path'=>$rel,'absolute'=>$abs];
    }

    private function resolveDeferredReferences(array $payload): void
    {
        foreach($this->deferred as $table=>$items)foreach($items as $item){$sourceValue=(string)$item['source'];$target=$this->ids[$item['parent']][$sourceValue]??$this->valueMaps[$item['parent']][$item['ref']][$sourceValue]??null;if($target===null)throw new RuntimeException('Relasi tertunda tidak dapat dipetakan.');$sourceRows=$payload['tables'][$table]??[];foreach($sourceRows as $source)if((string)($source[$item['column']]??'')===$sourceValue){$pk=$this->primary[$table][0]??null;if($pk&&isset($this->ids[$table][(string)$source[$pk]]))DB::table($table)->where($pk,$this->ids[$table][(string)$source[$pk]])->update([$item['column']=>$target]);}}
    }

    private function assertSupertonicMetadata(array $payload): void
    {
        if (count($payload['supertonic']['curriculum_index']['entries'] ?? []) !== 46) throw new RuntimeException('Manifest Supertonic tidak berisi 46 referensi.');
    }

    private function ensureLedger(): void
    {
        DB::statement('CREATE TABLE IF NOT EXISTS bacatepat_account_migration_imports (package_id CHAR(64) NOT NULL PRIMARY KEY, source_owner VARCHAR(80) NOT NULL, id_map_json LONGTEXT NOT NULL, created_rows_json LONGTEXT NOT NULL, media_paths_json LONGTEXT NOT NULL, imported_at TIMESTAMP NOT NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4');
    }
}
