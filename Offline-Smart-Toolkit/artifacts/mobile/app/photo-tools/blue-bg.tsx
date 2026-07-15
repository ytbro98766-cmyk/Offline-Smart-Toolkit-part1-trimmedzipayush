import React, { useState } from 'react';
import { View, Text, Image, StyleSheet } from 'react-native';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { replaceBackgroundWeb, downloadImageWeb } from '@/services/imageProcessing';

export default function BlueBgScreen() {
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
      const out = await replaceBackgroundWeb(uri, 0, 112, 192, 255);
      setResult(out);
      setSuccess('Passport blue background applied!');
    } catch { setError('Processing failed.'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Blue Background" processLabel="Apply Blue Background"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'blue_bg.png') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />
      <View style={[styles.preview, { borderColor: '#0070C040', backgroundColor: '#0070C0' }]}>
        <Text style={styles.previewTxt}>🟦  Passport Blue — RGB(0, 112, 192)</Text>
      </View>
      <View style={[styles.info, { backgroundColor: colors.muted }]}>
        <Text style={[styles.infoTxt, { color: colors.mutedForeground }]}>
          Standard passport/ID photo background blue. Used for Indian passport, visa, Aadhaar, and government ID photos.
        </Text>
      </View>
      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  preview: { marginTop: 16, padding: 14, borderRadius: 10, borderWidth: 1, alignItems: 'center' },
  previewTxt: { fontSize: 13, color: '#FFFFFF' },
  info: { marginTop: 10, padding: 12, borderRadius: 10 },
  infoTxt: { fontSize: 12, lineHeight: 18 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
