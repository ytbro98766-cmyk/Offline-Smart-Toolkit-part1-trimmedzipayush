import React from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet, Platform } from 'react-native';
import * as ImagePicker from 'expo-image-picker';
import { MaterialCommunityIcons } from '@expo/vector-icons';
import { useColors } from '@/hooks/useColors';

interface Props {
  onImageSelected: (uri: string) => void;
  currentUri?: string | null;
  label?: string;
}

export function ImageUploadWidget({ onImageSelected, currentUri, label }: Props) {
  const colors = useColors();

  const pick = async () => {
    const result = await ImagePicker.launchImageLibraryAsync({
      mediaTypes: ['images'],
      quality: 1,
      allowsEditing: false,
    });
    if (!result.canceled && result.assets[0]) {
      onImageSelected(result.assets[0].uri);
    }
  };

  if (currentUri) {
    return (
      <View style={styles.previewWrap}>
        <Image source={{ uri: currentUri }} style={styles.previewImg} resizeMode="cover" />
        <TouchableOpacity
          style={[styles.changeBtn, { backgroundColor: colors.card, borderColor: colors.border }]}
          onPress={pick}
          activeOpacity={0.8}
        >
          <MaterialCommunityIcons name="image-edit-outline" size={16} color={colors.foreground} />
          <Text style={[styles.changeTxt, { color: colors.foreground, fontFamily: 'Inter_500Medium' }]}>Change</Text>
        </TouchableOpacity>
      </View>
    );
  }

  return (
    <TouchableOpacity
      style={[styles.uploadArea, { backgroundColor: colors.muted, borderColor: colors.border }]}
      onPress={pick}
      activeOpacity={0.8}
    >
      <View style={[styles.iconCircle, { backgroundColor: colors.primary + '18' }]}>
        <MaterialCommunityIcons name="image-plus" size={32} color={colors.primary} />
      </View>
      <Text style={[styles.mainLabel, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>
        {label ?? 'Tap to select image'}
      </Text>
      <Text style={[styles.subLabel, { color: colors.mutedForeground, fontFamily: 'Inter_400Regular' }]}>
        JPG • JPEG • PNG • WEBP • BMP
      </Text>
      <View style={[styles.browseBtn, { backgroundColor: colors.primary }]}>
        <Text style={[styles.browseTxt, { fontFamily: 'Inter_600SemiBold' }]}>Browse File</Text>
      </View>
    </TouchableOpacity>
  );
}

const styles = StyleSheet.create({
  uploadArea: {
    borderWidth: 1.5,
    borderStyle: 'dashed',
    borderRadius: 14,
    padding: 28,
    alignItems: 'center',
    gap: 10,
  },
  iconCircle: {
    width: 64, height: 64, borderRadius: 32,
    alignItems: 'center', justifyContent: 'center',
  },
  mainLabel: { fontSize: 15 },
  subLabel: { fontSize: 12 },
  browseBtn: {
    marginTop: 4,
    paddingHorizontal: 24,
    paddingVertical: 10,
    borderRadius: 8,
  },
  browseTxt: { color: '#fff', fontSize: 13 },
  previewWrap: { position: 'relative', borderRadius: 14, overflow: 'hidden' },
  previewImg: { width: '100%', height: 220, borderRadius: 14 },
  changeBtn: {
    position: 'absolute',
    top: 10, right: 10,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingHorizontal: 12,
    paddingVertical: 7,
    borderRadius: 8,
    borderWidth: 1,
  },
  changeTxt: { fontSize: 12 },
});
