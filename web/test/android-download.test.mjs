import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {config} from '../tool/build.mjs';
import {androidDownloadPage} from '../src/android-download.js';

const metadata={ANDROID_RELEASE_URL:'https://github.com/owner/release-assets/releases/download/v1.0.0/bacatepat-1.0.0.apk',ANDROID_RELEASE_FILENAME:'bacatepat-1.0.0.apk',ANDROID_RELEASE_VERSION:'1.0.0+1',ANDROID_RELEASE_ABI:'universal',ANDROID_RELEASE_SIZE_BYTES:'43211234',ANDROID_RELEASE_SHA256:'a'.repeat(64),ANDROID_RELEASE_APPROVED:'true'};

test('unapproved APK has honest state and no download link',()=>{
  const html=androidDownloadPage(config({}).androidRelease);
  assert.match(html,/Aplikasi segera tersedia/);
  assert.doesNotMatch(html,/href="https:\/\/github\.com/);
});

test('only complete versioned GitHub release metadata creates download link',()=>{
  const release=config(metadata).androidRelease;
  assert.equal(release.available,true);
  const html=androidDownloadPage(release);
  assert.match(html,/bacatepat-1\.0\.0\.apk/);
  assert.match(html,/SHA-256/);
  assert.match(html,/rel="noopener noreferrer"/);
  assert.match(html,/Versi 1\.0\.0\+1/);
  assert.equal(config({...metadata,ANDROID_RELEASE_APPROVED:'false'}).androidRelease.available,false);
  for(const invalid of [
    {ANDROID_RELEASE_URL:'http://github.com/owner/release-assets/releases/download/v1.0.0/bacatepat-1.0.0.apk'},
    {ANDROID_RELEASE_URL:'https://evil.example/app.apk'},
    {ANDROID_RELEASE_URL:'https://github.com/owner/release-assets/releases/download/v1.0.0/other.apk'},
    {ANDROID_RELEASE_SHA256:''},
    {ANDROID_RELEASE_SIZE_BYTES:'0'},
    {ANDROID_RELEASE_ABI:'unknown'},
  ])assert.throws(()=>config({...metadata,...invalid}));
});

test('approved ARM64 and ARMv7 assets render separately while unapproved assets stay hidden',()=>{
  const assets={
    ANDROID_RELEASE_VERSION:'1.0.0+1',
    ANDROID_RELEASE_ARM64_URL:'https://github.com/owner/repo/releases/download/v1.0.0/bacatepat-1.0.0-arm64-v8a.apk',
    ANDROID_RELEASE_ARM64_FILENAME:'bacatepat-1.0.0-arm64-v8a.apk',
    ANDROID_RELEASE_ARM64_SIZE_BYTES:'26572070',
    ANDROID_RELEASE_ARM64_SHA256:'0'.repeat(64),
    ANDROID_RELEASE_ARMV7_URL:'https://github.com/owner/repo/releases/download/v1.0.0/bacatepat-1.0.0-armeabi-v7a.apk',
    ANDROID_RELEASE_ARMV7_FILENAME:'bacatepat-1.0.0-armeabi-v7a.apk',
    ANDROID_RELEASE_ARMV7_SIZE_BYTES:'24308464',
    ANDROID_RELEASE_ARMV7_SHA256:'1'.repeat(64),
    ANDROID_RELEASE_APPROVED:'false',
  };
  const pending=androidDownloadPage(config(assets).androidRelease);
  assert.match(pending,/Aplikasi segera tersedia/);
  assert.doesNotMatch(pending,/href="https:\/\/github\.com/);
  const release=config({...assets,ANDROID_RELEASE_APPROVED:'true'}).androidRelease;
  const html=androidDownloadPage(release);
  assert.equal(release.releases.length,2);
  assert.match(html,/ARM 64-bit/);
  assert.match(html,/ARM 32-bit/);
  assert.match(html,/SHA-256/);
});

test('login and public download route are wired without changing demo login',()=>{
  const app=readFileSync(new URL('../src/app.js',import.meta.url),'utf8');
  assert.match(app,/routes=\['\/'\,'\/unduh\/android'/);
  assert.match(app,/androidDownloadPage\(cfg\.androidRelease\)/);
  assert.match(app,/Unduh aplikasi Android/);
  assert.match(app,/mountDemoLogin/);
});
