<script setup>
import { ref, computed, nextTick, onBeforeUnmount } from 'vue';
import { useI18n } from 'vue-i18n';
import Hls from 'hls.js';
import Button from 'dashboard/components-next/button/Button.vue';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import CasefloodScreenAPI from 'dashboard/api/casefloodScreen';
import { startOffsetSeconds } from './startOffset';

const props = defineProps({
  conversationId: { type: Number, required: true },
  messageId: { type: Number, required: true },
});

const { t } = useI18n();
const dialogRef = ref(null);
const videoRef = ref(null);
const scope = ref('desktop');
const status = ref('idle');
const sentAtMs = ref(null);
let hls = null;
let playlistUrl = null;
let request = 0;

const sentAtLabel = computed(() => {
  if (sentAtMs.value === null) return '';
  const time = new Date(sentAtMs.value).toLocaleTimeString([], {
    hour: 'numeric',
    minute: '2-digit',
    second: '2-digit',
  });
  return t('CONVERSATION.CASEFLOOD_SCREEN.SENT_AT', { time });
});

const stopPlayer = () => {
  hls?.destroy();
  hls = null;
  if (playlistUrl) URL.revokeObjectURL(playlistUrl);
  playlistUrl = null;
};

const play = (playlist, atMs) => {
  const video = videoRef.value;
  if (!video) return;
  playlistUrl = URL.createObjectURL(
    new Blob([playlist], { type: 'application/vnd.apple.mpegurl' })
  );
  if (!Hls.isSupported()) {
    status.value = 'error';
    return;
  }
  hls = new Hls({ enableWorker: false });
  hls.once(Hls.Events.LEVEL_LOADED, (_event, data) => {
    video.currentTime = startOffsetSeconds(data.details.fragments, atMs);
  });
  hls.on(Hls.Events.ERROR, (_event, data) => {
    if (data.fatal) status.value = 'error';
  });
  hls.loadSource(playlistUrl);
  hls.attachMedia(video);
};

const load = async () => {
  request += 1;
  const mine = request;
  stopPlayer();
  status.value = 'loading';
  try {
    const { data } = await CasefloodScreenAPI.atMessage(
      props.conversationId,
      props.messageId,
      scope.value
    );
    if (mine !== request) return;
    sentAtMs.value = data.atMs;
    if (!data.segmentCount) {
      status.value = 'none';
      return;
    }
    status.value = 'ready';
    await nextTick();
    play(data.playlist, data.atMs);
  } catch (error) {
    if (mine !== request) return;
    status.value = error?.response?.status === 404 ? 'none' : 'error';
  }
};

const open = () => {
  dialogRef.value?.open();
  load();
};

const pick = next => {
  if (scope.value === next) return;
  scope.value = next;
  load();
};

const onClose = () => {
  request += 1;
  stopPlayer();
  status.value = 'idle';
};

onBeforeUnmount(stopPlayer);
</script>

<template>
  <div class="flex items-end">
    <Button
      v-tooltip.top="t('CONVERSATION.CASEFLOOD_SCREEN.TOOLTIP')"
      :label="t('CONVERSATION.CASEFLOOD_SCREEN.BUTTON')"
      icon="i-lucide-monitor-play"
      variant="ghost"
      color="slate"
      size="xs"
      @click="open"
    />
    <Dialog
      ref="dialogRef"
      width="4xl"
      :title="t('CONVERSATION.CASEFLOOD_SCREEN.TITLE')"
      :description="sentAtLabel"
      :show-confirm-button="false"
      :cancel-button-label="t('CONVERSATION.CASEFLOOD_SCREEN.CLOSE')"
      @close="onClose"
    >
      <div class="flex flex-col gap-3">
        <div class="flex gap-2">
          <Button
            :label="t('CONVERSATION.CASEFLOOD_SCREEN.DESKTOP')"
            size="sm"
            :variant="scope === 'desktop' ? 'solid' : 'faded'"
            :color="scope === 'desktop' ? 'blue' : 'slate'"
            @click="pick('desktop')"
          />
          <Button
            :label="t('CONVERSATION.CASEFLOOD_SCREEN.APP')"
            size="sm"
            :variant="scope === 'app' ? 'solid' : 'faded'"
            :color="scope === 'app' ? 'blue' : 'slate'"
            @click="pick('app')"
          />
        </div>
        <video
          v-show="status === 'ready'"
          ref="videoRef"
          class="w-full rounded-lg bg-n-alpha-black1 aspect-video"
          controls
          muted
          playsinline
        />
        <p
          v-if="status === 'loading'"
          class="text-sm text-n-slate-11 aspect-video flex items-center justify-center"
        >
          {{ t('CONVERSATION.CASEFLOOD_SCREEN.LOADING') }}
        </p>
        <p
          v-else-if="status === 'none'"
          class="text-sm text-n-slate-11 aspect-video flex items-center justify-center"
        >
          {{ t('CONVERSATION.CASEFLOOD_SCREEN.NONE') }}
        </p>
        <p
          v-else-if="status === 'error'"
          class="text-sm text-n-ruby-11 aspect-video flex items-center justify-center"
        >
          {{ t('CONVERSATION.CASEFLOOD_SCREEN.ERROR') }}
        </p>
      </div>
    </Dialog>
  </div>
</template>
