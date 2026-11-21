




public class IOEngine extends TWEngine {
  
  public IOEngine(PApplet p) {
    super(p);
    power.allowMinimizedMode = false;
    sound = new AudioModule();
  }
  
  public String getAppName() {
    return "SketchIO";
  }
  
  public String getVersion() {
    return "Not versioned yet";
  }
  
  public String[] FORCE_CACHE_MUSIC() {
    String[] forceCacheMusic = {
      "engine/music/default.wav"
    };
    return forceCacheMusic;
  }
  
  /*
  public class LegacyAudioModule {
    private Music streamerMusic;
    private Music streamerMusicFadeTo;
    
    private float musicFadeOut = 1.;
    public final float MUSIC_FADE_SPEED = 0.95;
    public final float PLAY_DELAY = 0.3;
    public HashMap<String, SoundFile> sounds;
    private AtomicBoolean musicReady = new AtomicBoolean(true);
    private boolean startupGStreamer = true;
    private boolean reloadMusic = false;
    private String reloadMusicPath = "";
    public       float  VOLUME_NORMAL = 1.;
    public       float  VOLUME_QUIET = 0.;
    public boolean CACHE_MISS_NO_MUSIC = false;
    public boolean WAIT_FOR_GSTREAMER_START = false;
    
    public final String MUSIC_CACHE_FILE = "music_cache_02.json";
    
    // For when porting to other platforms which don't support gstreamer (*ahem* android *ahem*) 
    public boolean DISABLE_GSTREAMER = false;
    
    
    // So that we can use both SoundFile and Movie types without complicated code
    class Music {
      final int NONE = 0;
      final int CACHED = 1;
      final int STREAM = 2;
      final int ANDROID = 3;
      int mode = 0;
      boolean cacheMiss = false;
      private Movie streamMusic;
      private SoundFile cachedMusic;
      private AndroidMedia androidMusic;
      String originalPath = "";
      float volume = 0.;
      
      // Load cached music
      public Music(String path) {
        originalPath = path;
        // If music is still loading, try and get cached entry
        if (loadingMusic()) {
          //console.log("Cache music mode");
          mode = CACHED;
          
          String cachePath = tryGetMusicCache(path);
          SoundFile m = null;
          if (cachePath.equals(path)) {
            // Cache doesn't exist.
          }
          else {
            m = new SoundFile(app, cachePath);
            // TODO: Load in separate thread.
          }
          
          
          
          if (m != null) {
            cachedMusic = m;
            cachedMusic.amp(1.0);
          }
          // If cache miss, this just means we can't play any music until gstreamer has loaded.
          else {
            // 3 cases here:
            // - Don't play any music while gstreamer is still starting up
            // - Load compressed if gstreamer is starting up (slow, only if file is small enough)
            // - Play loading music if gstreamer is still starting up and file in question is too long.
            {
              // Perform size approximation.
              // FLAC files not in this list due to them not being supported by soundfile
              // therefore loading music will play in place.
              final String ext = file.getExt(path);
              boolean playDefaultLoadingMusic = true;
              
              int COMPRESSED_MAX_SIZE = 1048576*5; // 5mb
              int UNCOMPRESSED_MAX_SIZE = 1048576*50; // 50mb
              
              // We are very careful with our memory.
              if (lowMemory) {
                COMPRESSED_MAX_SIZE = 1048576*1; // 1mb
                UNCOMPRESSED_MAX_SIZE = 1048576*10; // 10mb
              }
              
              // Compressed file formats can take long to decompress,
              // so we'll only allow a minute or two at most.
              if (ext.equals("mp3") || ext.equals("ogg")) {
                File f = new File(path);
                // Fits compressed size
                //console.log("Is compressed file "+f.length());
                playDefaultLoadingMusic = (f.length() > COMPRESSED_MAX_SIZE);
                //if (playDefaultLoadingMusic) console.log("EXCEEDS max file size");
              }
              
              // Uncompressed files are much faster to load.
              // Therefore we can have a much higher threashold for wav files
              else if (ext.equals("wav")) {
                File f = new File(path);
                //console.log("Is uncompressed file "+f.length());
                playDefaultLoadingMusic = (f.length() > UNCOMPRESSED_MAX_SIZE);
                //if (playDefaultLoadingMusic) console.log("EXCEEDS max file size");
              }
              
              // Determinining default music done
              // Load default music if it's available.
              if (playDefaultLoadingMusic) {
                if (sounds.containsKey("loadingmusic") && !CACHE_MISS_NO_MUSIC) {
                  cachedMusic = sounds.get("loadingmusic");
                  mode = CACHED;
                }
                // Otherwise don't play any music.
                else mode = NONE;
              }
              // Load and play the music.
              else {
                //console.log("Cache miss, direct load");
                cachedMusic = new SoundFile(app, path, false);  // Yes, on the main thread.
                mode = CACHED;
              }
            }
            // Later we can use it in the thing etc
          }
        }
        // Otherwise use gstreamer
        else {
          //console.log("Stream music mode");
          
          if (isAndroid()) {
            mode = ANDROID;
            androidMusic = new AndroidMedia(path);
          }
          else {
            mode = STREAM;
            if (!DISABLE_GSTREAMER)
              streamMusic = new Movie(app, path);
          }
        }
      }
      
      public void play() {
        if (mode == CACHED) {
          if (!cachedMusic.isPlaying()) cachedMusic.play(); 
        } 
        else if (mode == STREAM && !DISABLE_GSTREAMER) streamMusic.play();
        else if (mode == ANDROID) androidMusic.loop();     // Here we loop cus this ain't the half-working Movie library, we can freely do that
      }
      
      public void pause() {
        if (mode == CACHED) cachedMusic.pause(); 
        else if (mode == STREAM && !DISABLE_GSTREAMER) streamMusic.pause();
        else if (mode == ANDROID) androidMusic.pause();
      }
      
      public void stop() {
        if (mode == CACHED) cachedMusic.stop(); 
        else if (mode == STREAM && !DISABLE_GSTREAMER) streamMusic.stop();
        else if (mode == ANDROID) androidMusic.stop();
      }
      
      public boolean available() {
        if (mode == STREAM && !DISABLE_GSTREAMER) return streamMusic.available();
        // No need in android
        return true;
      }
      
      public void read() {
        if (mode == STREAM && !DISABLE_GSTREAMER) streamMusic.read();
        // No need in android
      }
      
      public void volume(float vol) {
        volume = vol;
        if (mode == CACHED) cachedMusic.amp(vol);
        else if (mode == STREAM && !DISABLE_GSTREAMER) streamMusic.volume(vol);
        else if (mode == ANDROID) androidMusic.volume(vol);
      }
      
      public float duration() {
        if (mode == CACHED) return cachedMusic.duration(); 
        else if (mode == STREAM && !DISABLE_GSTREAMER) return streamMusic.duration();
        // Since android loops we don't need to worry about this (for now).
        return 0.;
      }
      
      public float time() {
        if (mode == CACHED) return cachedMusic.position(); 
        else if (mode == STREAM && !DISABLE_GSTREAMER) return streamMusic.time();
        // Since android loops we don't need to worry about this (for now).
        return 0.;
      }
      
      public void sync(float expectedTime) {
        float currentTime = this.time();
        float tolerance = 0.05;
        if ((currentTime > expectedTime+tolerance) || (currentTime < expectedTime-tolerance)) {
          
          this.jump(expectedTime);
        }
      }
      
      public void jump(float pos) {
        try {
          if (mode == CACHED) cachedMusic.jump(pos); 
          else if (mode == STREAM && !DISABLE_GSTREAMER) streamMusic.jump(pos);
        }
        catch (RuntimeException e) {
          console.warn("Caught failed seek operation");
        }
        // Since android loops we don't need to worry about this (for now).
      }
      
      public boolean isPlaying() {
        if (mode == CACHED) return cachedMusic.isPlaying(); 
        else if (mode == STREAM && !DISABLE_GSTREAMER) return streamMusic.isPlaying();
        else if (mode == ANDROID) return androidMusic.isPlaying();
        return true;
      }
      
      public void setReady() {
        //if (mode == STREAM) streamMusic.playbin.setState(org.freedesktop.gstreamer.State.READY); 
      }
      
      public void playbinSetVolume(float vol) {
        volume = vol;
        if (mode == CACHED) {
          cachedMusic.amp(vol);
        }
        else if (mode == STREAM && !DISABLE_GSTREAMER) {
          streamMusic.playbin.setVolume(vol*masterVolume);
          streamMusic.playbin.getState();
        }
        else if (mode == ANDROID) {
          androidMusic.volume(vol);
        }
      }
      
      // When gstreamer finally loads, switches seamlessly to gstreamer version.
      // Note that this should not be called in android mode.
      public void switchMode() {
        if (!loadingMusic() && mode != STREAM) {
          
          if (!DISABLE_GSTREAMER) {
            streamMusic = new Movie(app, originalPath);
          
            // Transfer cachedMusic properties over to streammusic
            if (streamMusic != null) {
              streamMusic.volume(this.volume);
              
              // If cachedmusic exists then cachedmusic.isplaying = streammusic.isplaying
              // Otherwise mode must be NONE so we just kickstart the streamMusic.
              if (cachedMusic != null) {
                if (cachedMusic.isPlaying()) {
                  streamMusic.play();
                  delay(10);
                  streamMusic.jump(cachedMusic.position());
                }
              }
              else streamMusic.play();
              
              if (mode == CACHED) cachedMusic.stop();
            }
          }
          
          mode = STREAM;
        }
      }
    }
    
    public LegacyAudioModule() {
      // For now.
      if (isAndroid()) {
        DISABLE_GSTREAMER = true;
      }
      
      sounds = new HashMap<String, SoundFile>();
      CACHE_MUSIC = settings.getBoolean("music_caching", true) && enableCaching;
      VOLUME_NORMAL = settings.getFloat("volume_normal", 1f);
      VOLUME_QUIET = settings.getFloat("volume_quiet", 0.25f);
      CACHE_MISS_NO_MUSIC = settings.getBoolean("cache_miss_no_music", false);
      WAIT_FOR_GSTREAMER_START = settings.getBoolean("gstreamer_startup_wait", false);
      setMasterVolume(VOLUME_NORMAL);
      startupGStreamer = true;
    }
    
    public void setNormalVolume() {
      setMasterVolume(VOLUME_NORMAL);
    }
    
    public void setQuietVolume() {
      setMasterVolume(VOLUME_QUIET);
    }
    
    
    //@SuppressWarnings("unused")
    public void saveAsWav(SoundFile s, int sampleRate, String path) {
      // Android uses a completely different audio system and caching isn't needed 
      // (cus we don't need to wait for gstreamer to start up), so we disable caching
      // music, it's not needed.
      if (!isAndroid()) {
        AudioSample a = (AudioSample)s;
        
        // Only allow a maximum of a minute of audio data to be loaded
        int size = min(a.frames()*a.channels(), 60*a.channels()*sampleRate);
        float[] data = new float[size];
        a.read(data);
        int bitDepth = 16;
        int numChannels = a.channels();
  
        byte[] audioData = floatArrayToByteArray(data, bitDepth);
        
        saveByteArrayAsWAV(audioData, sampleRate, bitDepth, numChannels, path);
        
        updateMusicCache(path);
        
        stats.increase("music_cache_files", 1);
      }
      
      //// TODO: User may close application midway while creating wav which might end up
      //// in Timeway not loading.
    }

    //@SuppressWarnings("unused")
    private byte[] floatArrayToByteArray(float[] floatArray, int bitDepth) {
        ByteBuffer byteBuffer = ByteBuffer.allocate(floatArray.length * (bitDepth / 8));
        ByteOrder order = ByteOrder.LITTLE_ENDIAN;
        
        byteBuffer.order(order);

        if (bitDepth == 16) {
            ShortBuffer shortBuffer = byteBuffer.asShortBuffer();
            short[] shortArray = new short[floatArray.length];
            float MAX = float(Short.MAX_VALUE);
            for (int i = 0; i < floatArray.length; i++) {
                shortArray[i] = (short) (floatArray[i] * MAX);
            }
            shortBuffer.put(shortArray);
        } else if (bitDepth == 32) {
            FloatBuffer floatBuffer = byteBuffer.asFloatBuffer();
            floatBuffer.put(floatArray);
        } else {
            throw new IllegalArgumentException("Unsupported bit depth: " + bitDepth);
        }


        return byteBuffer.array();
    }
    
    
    
    // Basically checks for paths beginning with ?/ which means it's relative path
    // aka append "/path/to/Timeway/data/" at "?/"
    private String fromPossibleRelative(String path) {
      if (path == null) return null;
      
      if (path.length() > 1) {
        if (path.charAt(0) == '?' && path.charAt(1) == '/') {
          // Return relative path of timeway
          // Remember apppath includes /data/
          return APPPATH+path.substring(2);
        }
      }
      return path;
    }
    
    // Converts "C:/path/to/cache/data/" to "?/cache/data/"
    private String toPossibleRelative(String path) {
      
      path = path.replaceAll("\\\\", "/");
      // We want our cached paths to be relative
      if (path.contains(APPPATH)) {
        return "?/"+path.substring(APPPATH.length());
      }
      else {
        // Otherwise return path as is
        return path;
      }
    }
    
    
    // We don't wanna cache music files that are too small cus that will just use up unnecessary cache space.
    // At the same time, we don't wanna go over the max limit otherwise we could end up with a outofmemory exception.
    // Remember,
    // 10MB uncompressed = ~1 minute music
    private final int MIN_CACHE_SIZE = 1024*1024*6;
    private final int MAX_CACHE_SIZE = 1024*1024*60;   // Let's go with 60mb ram usage.
    private final int MAX_CACHE_SIZE_LOW_MEM = 1024*1024*20;
    private AtomicBoolean caching = new AtomicBoolean(false);
    
    // Pass forceScore = -1 to disable force score.
    private void updateMusicCache(final String ppath) {
      if (DISABLE_GSTREAMER) return;
      
      if ((!CACHE_MUSIC || isAndroid())) return;
      
      final String path = ppath.replaceAll("\\\\", "/");
      
      if (path.contains(CACHE_PATH)) return; // We ain't gonna cache cache files wtf.
      
      // Bug fix to avoid outofmemoryexception, find the size now, not later.
      // Because we're still loading up the sound file in the background, best we can do here is
      // make an estimate on how large the file will be.
      // Here's the rules:
      // wav: filesize*2
      // mp3: filesize*10
      // ogg: filesize*10
      // anything else: filesize*2
      int size = 0;
      int filesize = (int)(new File(path)).length();
      if (file.getExt(path).equals("wav")) size = filesize*2;
      else if (file.getExt(path).equals("mp3")) size = filesize*10;
      else if (file.getExt(path).equals("ogg")) size = filesize*10;
      else size = filesize*2;
      
      int maxCacheSize = MAX_CACHE_SIZE;
      if (lowMemory) {
        maxCacheSize = MAX_CACHE_SIZE_LOW_MEM;
      }
      
      // FLAC is not supported by soundfile so don't bother caching that.
      if (file.getExt(path).equals("flac") || size > maxCacheSize) {
        //console.log("flac file or file is way too big.");
        return;
      }
      
      // File too small, not worth caching as this will just waste storage space (it's better just to load it directly).
      if (size < MIN_CACHE_SIZE) {
        //console.log("File too small to be worth caching.");
        return;
      }
      
        boolean cacheLoaded = true;
        String cacheInfoPath = CACHE_PATH+MUSIC_CACHE_FILE;
        JSONObject json = null;
        if (file.exists(cacheInfoPath)) {
          try {
            json = app.loadJSONObject(cacheInfoPath);
            if (json == null) {
              //console.log("updateMusicCache: couldn't load music cache.");
              cacheLoaded = false;
            }
          }
          catch (RuntimeException e) {
            //console.log("updateMusicCache: something's wrong with the music cache json.");
            cacheLoaded = false;
          }
        }
        else cacheLoaded = false;
        
        if (!cacheLoaded || json == null) {
          json = new JSONObject();
        }
        
        
        
        // Save these for later, we'll need the below down there in the code.
        String tempCacheFilePath = null;
        
        boolean createNewEntry = json.isNull(toPossibleRelative(path));
        if (createNewEntry) {
          //console.log("no cache, creating new");
        }
        else {
          tempCacheFilePath = fromPossibleRelative(json.getJSONObject(toPossibleRelative(path)).getString("cache_path"));
          //console.log("existing cache path");
        }
        
        
        // Save the actual wav file as cache
        String cachedPath = "";
        final String ext = file.getExt(path);
        // Sometimes the entry can exist but not the cached file.
        // We can easily just re-create the entry if it's missing.
        
        // If it's a wav, there's no need to do converstions into the cache.
        // Just tell it that the original path is the cached path.
        if (ext.equals("wav")) {
          cachedPath = path;
          //obj.setString("cachePath", cachedFileName.replaceAll("\\\\", "/"));
        }
        // Otherwise, begin to load the compressed file, decompress it, and save as wav in cache folder.
        else {
          // 2 cases here:
          // - We're playing music that has never been cached before
          // - The music has a cache entry but the cache WAV file doesn't exist.
          String temp = "";
          // Entry already exists but wav file doesn't
          if (!createNewEntry) {
            if (tempCacheFilePath != null && tempCacheFilePath.length() > 0) {
              temp = tempCacheFilePath;
              // Only bother creating the new file if it doesn't exist
              if (file.exists(tempCacheFilePath)) return;  // Nothing more to do here.
            }
            else console.bugWarn("updateMusicCache: tempCacheFilePath read a non-existing json string or is null");
          }
          // Entry doesn't exist i.e. no cache whatsoever.
          else {
            temp = generateCachePath("wav");
          }
          
          // From here we go ahead and generate the cache wav file.
          
          final String cachedFilePathFinal = temp;
          cachedPath = cachedFilePathFinal;
          
          if (!DISABLE_GSTREAMER) {
            // Kickstart the thread that will cache the file.
            Thread t1 = new Thread(new Runnable() {
              public void run() {
                // As soon as we're not caching anymore, take the opportunity and set to true.
                // Otherwise, wait wait wait
                while (!caching.compareAndSet(false, true)) {
                  try {
                    Thread.sleep(10);
                  }
                  catch (InterruptedException e) {
                    // we don't care.
                  }
                }
                
                try {
                  PApplet.println("Caching "+path+"...");
                  SoundFile s = new SoundFile(app, path);
                  int samplerate = s.sampleRate();
                  // Bug fix: mp3 sampleRate() doesn't seem to be very accurate
                  // for mp3 files
                  // TODO: Read mp3/ogg header data and determine samplerate there.
                  //if (ext.equals("mp3")) {
                  //  samplerate = 48000;
                  //}
                  
                  saveAsWav(s, samplerate, cachedFilePathFinal);
                  s.removeFromCache();
                  System.gc();
                  PApplet.println("DONE SOUND CACHE "+cachedFilePathFinal);
                  
                }
                catch (RuntimeException e) {
                  console.warn("Sound caching error: "+e.getMessage());
                }
                // Release so that another thread can begin its caching process.
                caching.set(false);
              }
            }
            );
            //t1.setDaemon(true);
            t1.start();
          }
        }
        
        // Save to the cache info
        // If we get to this point, entry doesn't exist in the cache file/cache file doesn't exist.
        JSONObject obj = new JSONObject();
        obj.setString("cache_path", toPossibleRelative(cachedPath));
        json.setJSONObject(toPossibleRelative(path), obj);
        try {
          app.saveJSONObject(json, cacheInfoPath);
        }
        catch (RuntimeException e) {
          console.warn(e.getMessage());
          console.warn("Failed to write music cache file:");
        }
    }
    
    
    public String tryGetMusicCache(String originalPath) {
      String cacheFilePath = CACHE_PATH+MUSIC_CACHE_FILE;
      
      // TODO: Loading it each time is very inefficient, we should probably cache the cache.
      File f = new File(cacheFilePath);
      if (f.exists()) {
        JSONObject json;
        try {
          json = app.loadJSONObject(cacheFilePath);
          if (json == null) {
            //console.log("cache miss, info file null");
            return null;
          }
        }
        catch (RuntimeException e) {
          //console.log("cache miss, info file exception");
          return null;
        }
        
        
        // Check cache entry exists
        String originalPathRel = toPossibleRelative(originalPath);
        JSONObject entry = json.getJSONObject(originalPathRel);
        if (entry != null) {
          // Cache hit. Not done yet tho.
          String cachePath = fromPossibleRelative(entry.getString("cache_path"));
          
          
          // Check music file actually exists.
          if (file.exists(cachePath)) {
            //console.log("cache hit");
            return cachePath;
          }
          else {
            //console.log("cache miss, cache file doesnt exist");
            
          }
        }
        else {
          //console.log("cache miss, entry doesnt exist");
        }
      }
      else {
        //console.log("cache miss, info file doenst exist");
      }
      
      return originalPath;
    }
    
    
    // Ugly code but secure
    public boolean loadingMusic() {
      // In android, we use a completely different system that doesn't need loading.
      if (isAndroid()) return false;
      boolean ready = musicReady.get();
      //if (gstreamerLoading && ready) gstreamerLoading = false;
      
      // Not android and gstreamer is disabled.
      if (DISABLE_GSTREAMER) return true;
      
      return !ready;
    }
    
    public SoundFile getSound(String name) {
      SoundFile sound = sounds.get(name);
      if (sound == null) {
        console.bugWarn("getsound: Sound "+name+" doesn't exist!");
        return null;
      } else return sound;
    }
  
    public void playSound(String name) {
      playSound(name, 1.0);
    }
    
    public void playSoundOnce(String name) {
      SoundFile s = getSound(name);
      if (s != null) {
        if (!s.isPlaying()) s.play();
      }
    }
    
    public void pauseSound(String name) {
      SoundFile s = getSound(name);
      if (s != null) {
        if (s.isPlaying()) s.pause();
      }
    }
    
    public void playSound(String name, float pitch) {
      SoundFile s = getSound(name);
      if (s != null) {
        if (s.isPlaying()) s.stop();
        s.play(pitch);
      }
    }
  
    public void loopSound(String name) {
      // Don't want loads of annoying loops
      SoundFile s = getSound(name);
      if (s != null) {
        if (!s.isPlaying())
          s.loop();
      }
    }
    
    public void stopSound(String name) {
      SoundFile s = getSound(name);
      if (s != null) {
          s.stop();
      }
    }
    
  
    public void setSoundVolume(String name, float vol) {
      SoundFile s = getSound(name);
      if (s != null) s.amp(vol);
    }
    
    private float masterVolume = 1.;
    private float musicVolume = 1.;
     
    
    public void setMasterVolume(float vol) {
      masterVolume = vol;
      setMusicVolume(vol);
    }
    
    public void setMusicVolume(float vol) {
      musicVolume = vol;
      
      // Honestly, should really multiply this with the music's current volume so the volume funciton isn't
      // exclusive to master volumes, but it's not too much of a biggie right now.
      if (streamerMusic != null) streamerMusic.volume(vol);
      if (streamerMusicWithFade != null) streamerMusicFade.volume(vol);
    }
  
  
    // Plays background music directly from the hard drive without loading it into memory, and
    // loops the music when the end of the audio has been reached.
    // This is useful for playing background music, but shouldn't be used for sound effects
    // or randomly accessed sounds.
    // This technically uses an unintended quirk of the Movie library, as passing an audio file
    // instead of a video file still plays the file streamed from the disk.
  
    public void streamMusic(final String path) {
      // If still loading
      if (loadingMusic()) {
        reloadMusic = true;
        reloadMusicPath = path;
      }
      
      // Crash avoidance
      //if (crashAvoidance)
      
      // We don't need to boot up gstreamer in android cus gstreamer doesn't exist in android.
      if (startupGStreamer && !isAndroid()) {
        //console.log("startup gstreamer");
        // Start music and don't play anything (just want it to get past the inital delay of starting gstreamer.
        musicReady.set(false);
        Thread t1 = new Thread(new Runnable() {
          public void run() {
            if (!DISABLE_GSTREAMER) {
              Movie loadGstreamer = new Movie(app, path);
              loadGstreamer.play();
              loadGstreamer.stop();
            }
    
            musicReady.set(true);
          }
        }
        );
        //t1.setDaemon(true);
        t1.start();
        startupGStreamer = false;
      }
      // Play as normal
      else {
        //console.log("streammusic "+path);
        //if ((loadingMusic() && !CACHE_MUSIC) == false) {
          Thread t1 = new Thread(new Runnable() {
          public void run() {
            streamerMusic = loadNewMusic(path);
    
            if (streamerMusic != null)
              streamerMusic.play();
            }
          }
          );
          //t1.setDaemon(true);
          t1.start();
        //}
      }
    }
  
    private Music loadNewMusic(String path) {
      
      // Doesn't seem to throw an exception or report an error is the file isn't
      // found so let's do it ourselves.
      if (!file.exists(path)) {
        console.bugWarn("loadNewMusic: "+path+" doesn't exist!");
        return null;
      }
      
      Music newMusic = null;
  
      console.info("loadNewMusic: Starting "+path);
      try {
        // Automatically loads cached music if gstreamer has not started yet.
        newMusic = new Music(path);
      }
      catch (Exception e) {
        console.warn("Error while reading music: "+e.getClass().toString()+", "+e.getMessage());
      }
  
      if (newMusic == null) console.bugWarn("Couldn't read music; null returned");
      
      updateMusicCache(path);
  
      //  We're creating a new sound streamer, not a movie lmao.
      return newMusic;
    }
  
    public void stopMusic() {
      if (streamerMusic != null) {
        // We use pause instead of stop because stop can cause crashes
        streamerMusic.pause();
          
        streamerMusic = null;
      }
      if (streamerMusicFadeTo != null) {
        streamerMusicFadeTo.stop();
        streamerMusicFadeTo = null;
      }
    }
    
    // This is such a bad solution omg.
    // Rest assured that this will be replaced in due time.
    public void forceStopMusic() {
      if (streamerMusic != null) {
        // We use pause instead of stop because stop can cause crashes
        streamerMusic.stop();
          
        streamerMusic = null;
      }
      if (streamerMusicFadeTo != null) {
        streamerMusicFadeTo.stop();
        streamerMusicFadeTo = null;
      }
    }
    
    public void pauseMusic() {
      if (streamerMusic != null) {
        streamerMusic.pause();
      }
    }
    
    public void continueMusic() {
      if (streamerMusic != null) {
        streamerMusic.play();
      }
    }
  
    public void streamMusicWithFade(String path) {
      if (musicReady.get() == false) {
        reloadMusic = true;
        reloadMusicPath = path;
        //updateMusicCache(path);
      }
  
      // Temporary fix
      if (musicFadeOut < 1.) {
        if (streamerMusicFadeTo != null) {
          streamerMusicFadeTo.stop();
        }
      }
  
      // If no music is currently playing, don't bother fading out the music, just
      // start the music as normal.
      if (streamerMusic == null || isLoading()) {
        streamMusic(path);
        return;
      }
      
      streamerMusicFadeTo = loadNewMusic(path);
      if (streamerMusicFadeTo != null) {
        streamerMusicFadeTo.volume(0.);
        streamerMusicFadeTo.setReady();
      }
      musicFadeOut = 0.99;
    }
    
    public void fadeAndStopMusic() {
      //if (musicFadeOut < 1.) {
      //  if (streamerMusicFadeTo != null) {
      //    streamerMusicFadeTo.stop();
      //    streamerMusicFadeTo = null;
      //  }
      //  return;
      //}
      musicFadeOut = 0.99;
    }
    
    
    public void syncMusic(float expectedTime) {
      if (streamerMusic != null) {
        streamerMusic.sync(expectedTime);
      }
    }
    
    public float getCurrentMusicDuration() {
      if (streamerMusic != null) {
        return streamerMusic.duration();
      }
      return 0.0;
    }
    
    
    public int beat = 0;
    public int step = 0;
    
    private float bpm = 120f;
    private float musicTime = 0f;
    private boolean customTime = false;
    
    public void setCustomMusicTime(float t) {
      customTime = true;
      musicTime = t;
    }
    
    public void setMusicTimeAuto() {
      customTime = true;
    }
    
    public float getTime() {
      if (customTime) {
        return musicTime;
      }
      else {
        if (streamerMusic != null) {
          // TODO: getting time is slow for some reason.
          return streamerMusic.time();
        }
        return 0f;
      }
    }
    
    public void setBPM(float bpm) {
      this.bpm = bpm;
    }
    
    public float beatToTime(int beat) {
      float beatspersecond = 60f/bpm;
      return beatspersecond*((float)beat);
    }
    
    public float beatToTime(int beat, int step) {
      float beatspersecond = 60f/bpm;
      float stepsspersecond = beatspersecond/4f;
      return beatspersecond*((float)beat)+stepsspersecond*((float)step);
    }
    
    @SuppressWarnings("unused")
    public boolean beatBetween(int start, int end) {
      return false;
    }
    
    
    public float beatSaw(int beatoffset, int stepoffset, int everyxbeat) {
      if (everyxbeat == 0) everyxbeat = 1;
      float t = (getTime())+beatToTime(beatoffset, stepoffset);
    
      float beatspersecond = 60f/bpm;
      float beatfloat = (t/beatspersecond);
      int beat = (int)beatfloat;
    
      if (beat % everyxbeat == 0) return 1f-(beatfloat-(float)beat);
      else return 0f;
    }
    
    public float framesPerBeat() {
      float beatspersecond = 60f/bpm;
      float framesPerBeat = (display.BASE_FRAMERATE*beatspersecond);
      return framesPerBeat;
    }
    
    public float framesPerQuarter() {
      return framesPerBeat()/4f;
    }
    
    public float beatSaw(int beatoffset, int everyxbeat) {
      return beatSaw(beatoffset, 0, everyxbeat);
    }
    
    public float beatSaw(int beatoffset) {
      return beatSaw(beatoffset, 0, 1);
    }
    
    public float beatSawOffbeat(int beatoffset, int everyxbeat) {
      return beatSaw(beatoffset, 2, everyxbeat);
    }
    
    public float beatSaw() {
      return beatSaw(0, 0, 1);
    }
    
    public float stepSaw(int offset) {
      float t = (getTime())+beatToTime(0, offset);
    
      float beatspersecond = 60f/bpm;
      float stepfloat = (t/(beatspersecond/4f));
    
      return 1f-(stepfloat-(float)((int)stepfloat));
    }
    
    
    private void processBeat() {
      float t = 0f;
      if (customTime) {
        t = musicTime;
      }
      else {
        if (streamerMusic != null) {
          // TODO: getting time is slow for some reason.
          t = streamerMusic.time();
        }
        musicTime = t;
      }
      if (bpm == 0f) return;
      
      float beatspersecond = 60f/bpm;

      float beatfloat = (t/beatspersecond);
      float stepfloat = (t/(beatspersecond/4f));
    
      beat = (int)beatfloat;
      step = ((int)stepfloat)%4;
      
      if (!customTime) {
        
      }
    }
    
    public boolean musicIsPlaying() {
      if (streamerMusic != null) {
        // TODO: getting time is slow for some reason.
        return streamerMusic.isPlaying();
      }
      return false;
    }
  
    public void processSound() {
      processBeat();
      
      // Once gstreamer has loaded up, begin playing the music we actually want to play.
      if (reloadMusic && !loadingMusic()) {
        if (CACHE_MUSIC && !isAndroid()) {
          if (streamerMusic != null) streamerMusic.switchMode();
          if (streamerMusicFadeTo != null) streamerMusicFadeTo.switchMode();
          
        }
        else {
          stopMusic();
          streamMusic(reloadMusicPath);
        }
        
        reloadMusic = false;
      }
      

      // Fade the music.
      boolean useNewLibraryVersion = false; // javaPlatform >= 17;
      
      if (musicFadeOut < 1.) {
        if (musicFadeOut > 0.005 && !useNewLibraryVersion) {
          // Fade the old music out
          float vol = musicFadeOut *= PApplet.pow(MUSIC_FADE_SPEED, display.getDelta());
          if (streamerMusic != null) {
            streamerMusic.playbinSetVolume(vol);
          }


          // Fade the new music in.
          if (streamerMusicFadeTo != null) {
            streamerMusicFadeTo.play();
            streamerMusicFadeTo.volume((1.-vol)*masterVolume*musicVolume);
          } 
          
          
          //else 
          //  console.bugWarnOnce("streamMusicFadeTo shouldn't be null here.");
        } else {
          if (streamerMusic != null) {
            streamerMusic.stop();
            streamerMusic = null;
          }
          if (streamerMusicFadeTo != null) streamerMusic = streamerMusicFadeTo;
          if (useNewLibraryVersion) streamerMusic.play();
          musicFadeOut = 1.;
        }
      }



      if (streamerMusic != null) {
        // Don't wanna change the volume on cached music
        if (!loadingMusic())
          streamerMusic.volume(masterVolume*musicVolume);
          
        if (streamerMusic.available() == true) {
          streamerMusic.read();
        }
        float error = 0.1;

        // PERFORMANCE ISSUE: streamMusic.time()
        
        // If the music has finished playing, jump to beginning to play again.
        if (isAndroid()) {
          
        }
        else {
          if (streamerMusic.time() >= streamerMusic.duration()-error) {
            streamerMusic.jump(0.);
            if (!streamerMusic.isPlaying()) {
              streamerMusic.play();
            }
          }
        }
      }
    }
    
    // End of the module
  }
  */
  
  public void displaySketchioInput() {
    if (inputPromptShown) {
      app.fill(100);
      app.stroke(200);
      app.strokeWeight(2);
      float promptWi = 600;
      float promptHi = 250;
      app.rect(display.WIDTH/2-promptWi/2, display.HEIGHT/2-promptHi/2, promptWi, promptHi);
      displayInputPrompt();
    }
  }
  
  public void engine() {
    super.engine();
    allowShowCommandPrompt = !input.typingActive();
  }
    
}
