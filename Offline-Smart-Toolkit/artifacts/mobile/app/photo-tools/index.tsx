import React, { useState } from 'react';
import {
  View, Text, ScrollView, TextInput, TouchableOpacity,
  StyleSheet, Platform,
} from 'react-native';
import { useRouter } from 'expo-router';
import { MaterialCommunityIcons } from '@expo/vector-icons';
import { LinearGradient } from 'expo-linear-gradient';
import { useColors } from '@/hooks/useColors';
import { useTheme } from '@/context/ThemeContext';

const PHOTO_TOOLS = [
  { id: 'bg-remove',    name: 'Background Remove', desc: 'Remove photo background',          icon: 'image-filter-none',      color: '#10B981', route: '/photo-tools/bg-remove' },
  { id: 'passport',     name: 'Passport Photo',    desc: 'Create passport size photos',       icon: 'card-account-details',   color: '#3B82F6', route: '/photo-tools/passport' },
  { id: 'resize',       name: 'Photo Resize',      desc: 'Resize to any dimension',           icon: 'image-size-select-large',color: '#06B6D4', route: '/photo-tools/resize' },
  { id: 'crop',         name: 'Photo Crop',        desc: 'Crop with ratio presets',           icon: 'crop',                   color: '#F59E0B', route: '/photo-tools/crop' },
  { id: 'compress',     name: 'Photo Compress',    desc: 'Reduce file size',                  icon: 'archive-arrow-down',     color: '#F97316', route: '/photo-tools/compress' },
  { id: 'enhance',      name: 'Photo Enhance',     desc: 'Brightness, contrast, saturation',  icon: 'auto-fix',               color: '#8B5CF6', route: '/photo-tools/enhance' },
  { id: 'rotate-flip',  name: 'Rotate & Flip',     desc: 'Rotate 90°/180° or flip',           icon: 'rotate-right',           color: '#6366F1', route: '/photo-tools/rotate-flip' },
  { id: 'mirror',       name: 'Mirror Tool',       desc: 'Mirror horizontally/vertically',    icon: 'flip-horizontal',        color: '#64748B', route: '/photo-tools/mirror' },
  { id: 'converter',    name: 'Image Converter',   desc: 'Convert between formats',           icon: 'file-replace-outline',   color: '#EC4899', route: '/photo-tools/converter' },
  { id: 'watermark',    name: 'Watermark Tool',    desc: 'Add text watermarks',               icon: 'watermark',              color: '#10B981', route: '/photo-tools/watermark' },
  { id: 'batch-resize', name: 'Batch Resize',      desc: 'Resize multiple images at once',    icon: 'image-multiple-outline', color: '#3B82F6', route: '/photo-tools/batch-resize' },
  { id: 'face-center',  name: 'Face Center Tool',  desc: 'Auto-center face for passport',     icon: 'face-recognition',       color: '#06B6D4', route: '/photo-tools/face-center' },
  { id: 'white-bg',     name: 'White Background',  desc: 'Replace with pure white background',icon: 'square-outline',         color: '#64748B', route: '/photo-tools/white-bg' },
  { id: 'blue-bg',      name: 'Blue Background',   desc: 'Passport blue background',          icon: 'square',                 color: '#3B82F6', route: '/photo-tools/blue-bg' },
  { id: 'red-bg',       name: 'Red Background',    desc: 'Red background replacement',        icon: 'square',                 color: '#EF4444', route: '/photo-tools/red-bg' },
  { id: 'transparent',  name: 'Transparent PNG',   desc: 'Export with transparent background',icon: 'image-off-outline',      color: '#8B5CF6', route: '/photo-tools/transparent' },
];

export default function PhotoToolsScreen() {
  const colors = useColors();
  const { isDark } = useTheme();
  const router = useRouter();
  const [query, setQuery] = useState('');

  const topPad = Platform.OS === 'web' ? 67 : 50;
  const filtered = query.trim()
    ? PHOTO_TOOLS.filter(t =>
        t.name.toLowerCase().includes(query.toLowerCase()) ||
        t.desc.toLowerCase().includes(query.toLowerCase()))
    : PHOTO_TOOLS;

  return (
    <View style={[styles.container, { backgroundColor: colors.background }]}>
      {/* Header */}
      <View style={[styles.header, { paddingTop: topPad + 8, borderBottomColor: colors.border, backgroundColor: colors.background }]}>
        <TouchableOpacity onPress={() => router.back()} style={styles.iconBtn}>
          <MaterialCommunityIcons name="arrow-left" size={24} color={colors.foreground} />
        </TouchableOpacity>
        <View style={styles.headerText}>
          <Text style={[styles.headerTitle, { color: colors.foreground, fontFamily: 'Inter_700Bold' }]}>Photo Tools</Text>
          <Text style={[styles.headerSub, { color: colors.mutedForeground, fontFamily: 'Inter_400Regular' }]}>
            Professional photo editing & document tools
          </Text>
        </View>
        <View style={[styles.countBadge, { backgroundColor: '#10B98118' }]}>
          <Text style={[styles.countTxt, { color: '#10B981', fontFamily: 'Inter_600SemiBold' }]}>16 tools</Text>
        </View>
      </View>

      {/* Search */}
      <View style={[styles.searchWrap, { backgroundColor: colors.background }]}>
        <View style={[styles.searchBox, { backgroundColor: colors.muted }]}>
          <MaterialCommunityIcons name="magnify" size={20} color={colors.mutedForeground} />
          <TextInput
            value={query}
            onChangeText={setQuery}
            placeholder="Search photo tools…"
            placeholderTextColor={colors.mutedForeground}
            style={[styles.searchInput, { color: colors.foreground, fontFamily: 'Inter_400Regular' }]}
          />
          {query.length > 0 && (
            <TouchableOpacity onPress={() => setQuery('')}>
              <MaterialCommunityIcons name="close" size={18} color={colors.mutedForeground} />
            </TouchableOpacity>
          )}
        </View>
      </View>

      {/* Offline badge */}
      <View style={[styles.offlineBadge, { backgroundColor: '#10B98108', borderColor: '#10B98128' }]}>
        <MaterialCommunityIcons name="wifi-off" size={14} color="#10B981" />
        <Text style={[styles.offlineText, { fontFamily: 'Inter_400Regular' }]}>
          100% Offline • All processing done locally on your device
        </Text>
      </View>

      {/* Grid */}
      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.grid}
        showsVerticalScrollIndicator={false}
      >
        {filtered.length === 0 ? (
          <View style={styles.empty}>
            <MaterialCommunityIcons name="magnify-close" size={48} color={colors.mutedForeground} />
            <Text style={[styles.emptyTxt, { color: colors.mutedForeground, fontFamily: 'Inter_400Regular' }]}>
              No tools found for "{query}"
            </Text>
          </View>
        ) : (
          <View style={styles.gridRow}>
            {filtered.map(tool => (
              <TouchableOpacity
                key={tool.id}
                style={[styles.card, { backgroundColor: colors.card, borderColor: colors.border }]}
                onPress={() => router.push(tool.route as any)}
                activeOpacity={0.82}
              >
                <LinearGradient
                  colors={[tool.color + '22', tool.color + '08']}
                  style={styles.cardGradient}
                  start={{ x: 0, y: 0 }}
                  end={{ x: 1, y: 1 }}
                >
                  <View style={[styles.cardIcon, { backgroundColor: tool.color + '22' }]}>
                    <MaterialCommunityIcons name={tool.icon as any} size={26} color={tool.color} />
                  </View>
                  <Text style={[styles.cardName, { color: colors.foreground, fontFamily: 'Inter_700Bold' }]} numberOfLines={2}>
                    {tool.name}
                  </Text>
                  <Text style={[styles.cardDesc, { color: colors.mutedForeground, fontFamily: 'Inter_400Regular' }]} numberOfLines={2}>
                    {tool.desc}
                  </Text>
                </LinearGradient>
              </TouchableOpacity>
            ))}
          </View>
        )}
        <View style={{ height: 32 }} />
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1 },
  header: {
    flexDirection: 'row', alignItems: 'center',
    paddingHorizontal: 12, paddingBottom: 12,
    borderBottomWidth: 1, gap: 10,
  },
  iconBtn: { padding: 8, borderRadius: 8 },
  headerText: { flex: 1 },
  headerTitle: { fontSize: 18 },
  headerSub: { fontSize: 11, marginTop: 1 },
  countBadge: { paddingHorizontal: 10, paddingVertical: 4, borderRadius: 20 },
  countTxt: { fontSize: 12 },
  searchWrap: { paddingHorizontal: 16, paddingVertical: 10 },
  searchBox: {
    flexDirection: 'row', alignItems: 'center',
    borderRadius: 12, paddingHorizontal: 12, paddingVertical: 10, gap: 8,
  },
  searchInput: { flex: 1, fontSize: 14, padding: 0 },
  offlineBadge: {
    flexDirection: 'row', alignItems: 'center', gap: 8,
    marginHorizontal: 16, marginBottom: 8,
    paddingHorizontal: 12, paddingVertical: 8,
    borderRadius: 8, borderWidth: 1,
  },
  offlineText: { fontSize: 11, color: '#10B981', flex: 1 },
  scroll: { flex: 1 },
  grid: { paddingHorizontal: 10 },
  gridRow: { flexDirection: 'row', flexWrap: 'wrap' },
  card: {
    width: '46%', margin: '2%',
    borderRadius: 16, borderWidth: 1,
    overflow: 'hidden',
  },
  cardGradient: { padding: 16, minHeight: 130 },
  cardIcon: {
    width: 48, height: 48, borderRadius: 12,
    alignItems: 'center', justifyContent: 'center',
    marginBottom: 10,
  },
  cardName: { fontSize: 13, marginBottom: 4, lineHeight: 18 },
  cardDesc: { fontSize: 11, lineHeight: 16 },
  empty: { flex: 1, alignItems: 'center', paddingTop: 60, gap: 12 },
  emptyTxt: { fontSize: 14 },
});
