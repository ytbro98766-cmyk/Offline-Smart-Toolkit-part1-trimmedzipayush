import React, { useState } from 'react';
import { View, Text, Image, StyleSheet } from 'react-native';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { replaceBackgroundWeb, downloadImageWeb } from '@/services/imageProcessing';

export default function TransparentScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await replaceBackgroundWeb(uri, 0, 0, 0, 0);
      setResult(out);
      setSuccess('Background removed — transparent PNG ready!');
    } catch { setError('Processing failed.'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Transparent PNG" processLabel="Make Transparent"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'transparent.png') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />
      <View style={[styles.checkered, { borderColor: colors.border }]}>
        <Text style={[styles.checkTxt, { color: colors.mutedForeground }]}>
          Checkerboard = Transparent  ·  Output is PNG with alpha channel
        </Text>
      </View>
      <View style={[styles.info, { backgroundColor: colors.muted }]}>
        <Text style={[styles.infoTxt, { color: colors.mutedForeground }]}>
          Removes the background and exports as a transparent PNG. Best for logos, stamps, and signatures on plain backgrounds.
        </Text>
      </View>
      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  checkered: { marginTop: 16, padding: 14, borderRadius: 10, borderWidth: 1, alignItems: 'center', backgroundColor: '#f0f0f0' },
  checkTxt: { fontSize: 12, textAlign: 'center' },
  info: { marginTop: 10, padding: 12, borderRadius: 10 },
  infoTxt: { fontSize: 12, lineHeight: 18 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
