(function () {
  const taskVisionVersion = '0.10.21';
  const faceModelUrl =
    'https://storage.googleapis.com/mediapipe-models/face_detector/blaze_face_short_range/float16/1/blaze_face_short_range.tflite';
  const objectModelUrl =
    'https://storage.googleapis.com/mediapipe-models/object_detector/efficientdet_lite0/float32/1/efficientdet_lite0.tflite';

  let stream;
  let video;
  let faceDetector;
  let objectDetector;
  let animationFrame;
  let lastDetectionAt = 0;
  let onEvent;
  let onBlur;
  let onVisibilityChange;
  let running = false;
  let tabOnly = false;

  function emit(kind, message) {
    if (onEvent) {
      onEvent(kind, message);
    }
  }

  async function createDetectors() {
    const vision = await import(
      `https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@${taskVisionVersion}/vision_bundle.mjs`
    );
    const fileset = await vision.FilesetResolver.forVisionTasks(
      `https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@${taskVisionVersion}/wasm`,
    );
    faceDetector = await vision.FaceDetector.createFromOptions(fileset, {
      baseOptions: {
        modelAssetPath: faceModelUrl,
        delegate: 'CPU',
      },
      runningMode: 'VIDEO',
      minDetectionConfidence: 0.6,
    });
    objectDetector = await vision.ObjectDetector.createFromOptions(fileset, {
      baseOptions: {
        modelAssetPath: objectModelUrl,
        delegate: 'CPU',
      },
      runningMode: 'VIDEO',
      scoreThreshold: 0.45,
      maxResults: 10,
    });
  }

  function closeDetectors() {
    faceDetector?.close();
    objectDetector?.close();
    faceDetector = null;
    objectDetector = null;
  }

  function cameraViolation() {
    if (!video || video.readyState < HTMLMediaElement.HAVE_CURRENT_DATA) {
      return null;
    }

    const faces = faceDetector.detectForVideo(video, performance.now()).detections;
    const objects = objectDetector
      .detectForVideo(video, performance.now())
      .detections;
    const people = objects.filter((item) =>
      item.categories.some((category) => category.categoryName === 'person'),
    );
    if (faces.length === 0) {
      return 'No face is visible.';
    }
    if (faces.length > 1 || people.length > 1) {
      return 'More than one person is visible.';
    }
    const cellPhoneVisible = objects.some((item) =>
      item.categories.some(
        (category) =>
          category.categoryName === 'cell phone' ||
          category.categoryName === 'mobile phone',
      ),
    );
    if (cellPhoneVisible) {
      return 'A cell phone is visible.';
    }
    return null;
  }

  function inspectFrame(now) {
    if (!running || tabOnly) {
      return;
    }
    if (now - lastDetectionAt >= 250) {
      lastDetectionAt = now;
      try {
        emit('camera', cameraViolation() || '');
      } catch (error) {
        closeDetectors();
        tabOnly = true;
        emit('model_error', String(error));
        return;
      }
    }
    animationFrame = requestAnimationFrame(inspectFrame);
  }

  async function loadModels() {
    closeDetectors();
    try {
      await createDetectors();
      tabOnly = false;
      lastDetectionAt = 0;
      animationFrame = requestAnimationFrame(inspectFrame);
      return true;
    } catch (error) {
      closeDetectors();
      return false;
    }
  }

  function stop() {
    running = false;
    if (animationFrame) {
      cancelAnimationFrame(animationFrame);
      animationFrame = null;
    }
    if (onBlur) {
      window.removeEventListener('blur', onBlur);
      onBlur = null;
    }
    if (onVisibilityChange) {
      document.removeEventListener('visibilitychange', onVisibilityChange);
      onVisibilityChange = null;
    }
    closeDetectors();
    if (stream) {
      stream.getTracks().forEach((track) => track.stop());
      stream = null;
    }
    if (video) {
      video.srcObject = null;
      video = null;
    }
    onEvent = null;
  }

  async function start(videoElement, eventHandler) {
    stop();
    if (!navigator.mediaDevices?.getUserMedia) {
      throw new Error('This browser does not support camera access.');
    }
    video = videoElement;
    onEvent = eventHandler;
    stream = await navigator.mediaDevices.getUserMedia({
      audio: false,
      video: { facingMode: 'user' },
    });
    video.srcObject = stream;
    video.muted = true;
    video.playsInline = true;
    await video.play();
    running = true;
    tabOnly = false;
    onBlur = () => emit('tab', 'The browser window lost focus.');
    onVisibilityChange = () => {
      if (document.visibilityState === 'hidden') {
        emit('tab', 'The test tab is no longer visible.');
      }
    };
    window.addEventListener('blur', onBlur);
    document.addEventListener('visibilitychange', onVisibilityChange);
    return loadModels();
  }

  window.skillSightProctor = {
    start,
    retryModels: loadModels,
    continueWithTabOnly() {
      tabOnly = true;
      if (animationFrame) {
        cancelAnimationFrame(animationFrame);
        animationFrame = null;
      }
      closeDetectors();
      if (stream) {
        stream.getTracks().forEach((track) => track.stop());
        stream = null;
      }
      if (video) {
        video.srcObject = null;
        video = null;
      }
    },
    stop,
  };
})();
