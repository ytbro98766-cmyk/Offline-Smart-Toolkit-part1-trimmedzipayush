import React from 'react';
import {
  View, Text, ScrollView, TouchableOpacity,
  StyleSheet, ActivityIndicator, Platform,
} from 'react-native';
import { useRouter } from 'expo-router';
import { MaterialCommunityIcons, Feather } from '@expo/vector-icons';
import { useColors } from '@/hooks/useColors';

interface Props {
  title: string;
  processLabel?: string;
  onProcess?: () => void;
  onDownload?: () => void;
  onReset?: () => void;
  processing?: boolean;
  hasResult?: boolean;
  errorMessage?: string | null;
  successMessage?: string | null;
  children: React.ReactNode;
}

export function ToolScaffold({
  title, processLabel = 'Process', onProcess, onDownload, onReset,
  processing = false, hasResult = false, errorMessage, successMessage, children,
}: Props) {
  const colors = useColors();
  const router = useRouter();

  return (
    <View style={[styles.container, { backgroundColor: colors.background }]}>
      {/* Header */}
      <View style={[styles.header, { borderBottomColor: colors.border, backgroundColor: colors.background }]}>
        <TouchableOpacity onPress={() => router.back()} style={styles.backBtn}>
          <MaterialCommunityIcons name="arrow-left" size={22} color={colors.foreground} />
        </TouchableOpacity>
        <Text style={[styles.title, { color: colors.foreground, fontFamily: 'Inter_700Bold' }]} numberOfLines={1}>
          {title}
        </Text>
      </View>

      {/* Content */}
      <ScrollView style={styles.scroll} contentContainerStyle={styles.scrollContent} showsVerticalScrollIndicator={false}>
        {children}

        {errorMessage ? (
          <View style={[styles.statusBanner, { backgroundColor: '#EF444418', borderColor: '#EF444440' }]}>
            <MaterialCommunityIcons name="alert-circle-outline" size={18} color="#EF4444" />
            <Text style={[styles.statusText, { color: '#EF4444', fontFamily: 'Inter_400Regular' }]}>{errorMessage}</Text>
          </View>
        ) : null}

        {successMessage ? (
          <View style={[styles.statusBanner, { backgroundColor: '#10B98118', borderColor: '#10B98140' }]}>
            <MaterialCommunityIcons name="check-circle-outline" size={18} color="#10B981" />
            <Text style={[styles.statusText, { color: '#10B981', fontFamily: 'Inter_400Regular' }]}>{successMessage}</Text>
          </View>
        ) : null}

        <View style={{ height: 100 }} />
      </ScrollView>

      {/* Bottom Action Bar */}
      <View style={[styles.actionBar, { backgroundColor: colors.card, borderTopColor: colors.border }]}>
        {onReset && (
          <TouchableOpacity
            style={[styles.resetBtn, { borderColor: colors.border }]}
            onPress={onReset}
            activeOpacity={0.7}
          >
            <MaterialCommunityIcons name="refresh" size={18} color={colors.mutedForeground} />
            <Text style={[styles.resetText, { color: colors.mutedForeground, fontFamily: 'Inter_400Regular' }]}>Reset</Text>
          </TouchableOpacity>
        )}

        {hasResult && onDownload ? (
          <TouchableOpacity
            style={[styles.actionBtn, { backgroundColor: '#10B981', flex: 1 }]}
            onPress={onDownload}
            activeOpacity={0.85}
          >
            <MaterialCommunityIcons name="download" size={18} color="#fff" />
            <Text style={[styles.actionText, { fontFamily: 'Inter_600SemiBold' }]}>Download</Text>
          </TouchableOpacity>
        ) : onProcess ? (
          <TouchableOpacity
            style={[styles.actionBtn, { backgroundColor: colors.primary, flex: 1, opacity: processing ? 0.7 : 1 }]}
            onPress={processing ? undefined : onProcess}
            activeOpacity={0.85}
          >
            {processing ? (
              <ActivityIndicator size="small" color="#fff" />
            ) : (
              <MaterialCommunityIcons name="play" size={18} color="#fff" />
            )}
            <Text style={[styles.actionText, { fontFamily: 'Inter_600SemiBold' }]}>
              {processing ? 'Processing…' : processLabel}
            </Text>
          </TouchableOpacity>
        ) : null}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1 },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 8,
    paddingTop: Platform.OS === 'web' ? 67 : 50,
    paddingBottom: 12,
    borderBottomWidth: 1,
    gap: 8,
  },
  backBtn: { padding: 8, borderRadius: 8 },
  title: { flex: 1, fontSize: 18 },
  scroll: { flex: 1 },
  scrollContent: { padding: 16 },
  statusBanner: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: 8,
    padding: 12,
    borderRadius: 10,
    borderWidth: 1,
    marginTop: 12,
  },
  statusText: { flex: 1, fontSize: 13, lineHeight: 18 },
  actionBar: {
    flexDirection: 'row',
    gap: 10,
    paddingHorizontal: 16,
    paddingTop: 12,
    paddingBottom: Platform.OS === 'web' ? 20 : 28,
    borderTopWidth: 1,
  },
  resetBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingHorizontal: 16,
    paddingVertical: 13,
    borderRadius: 10,
    borderWidth: 1,
  },
  resetText: { fontSize: 14 },
  actionBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
    paddingVertical: 14,
    borderRadius: 10,
  },
  actionText: { color: '#fff', fontSize: 15 },
});
