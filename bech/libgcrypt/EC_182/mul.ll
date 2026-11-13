; ModuleID = 'mul.ll'
source_filename = "llvm-link"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.gcry_mpi = type { i32, i32, i32, i32, [2 x i32] }
%struct.gcry_mpi_point = type { %struct.gcry_mpi, %struct.gcry_mpi, %struct.gcry_mpi }
%struct.smack_value = type { i8* }

@.str = private unnamed_addr constant [32 x i8] c"mpi_swap_cond: different sizes\0A\00", align 1

; Function Attrs: noinline nounwind uwtable
define dso_local void @ec_mul_point_163(%struct.gcry_mpi_point* %0, %struct.gcry_mpi* %1, %struct.gcry_mpi_point* %2) #0 !dbg !22 {
  %4 = alloca %struct.gcry_mpi_point, align 4
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %0, metadata !46, metadata !DIExpression()), !dbg !47
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %1, metadata !48, metadata !DIExpression()), !dbg !47
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %2, metadata !49, metadata !DIExpression()), !dbg !47
  %5 = call i32 @_gcry_mpi_get_nbits(%struct.gcry_mpi* %1), !dbg !50
  call void @llvm.dbg.value(metadata i32 %5, metadata !51, metadata !DIExpression()), !dbg !47
  %6 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !52
  call void @_gcry_mpi_set_ui(%struct.gcry_mpi* %6, i64 0), !dbg !52
  %7 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !53
  call void @_gcry_mpi_set_ui(%struct.gcry_mpi* %7, i64 1), !dbg !53
  %8 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !54
  call void @_gcry_mpi_set_ui(%struct.gcry_mpi* %8, i64 1), !dbg !54
  %9 = icmp ne %struct.gcry_mpi* %1, null, !dbg !55
  br i1 %9, label %10, label %27, !dbg !55

10:                                               ; preds = %3
  %11 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 3, !dbg !55
  %12 = load i32, i32* %11, align 4, !dbg !55
  %13 = and i32 %12, 1, !dbg !55
  %14 = icmp ne i32 %13, 0, !dbg !55
  br i1 %14, label %15, label %27, !dbg !57

15:                                               ; preds = %10
  call void @llvm.dbg.declare(metadata %struct.gcry_mpi_point* %4, metadata !58, metadata !DIExpression()), !dbg !60
  call void @point_init(%struct.gcry_mpi_point* %4), !dbg !61
  %16 = sub i32 %5, 1, !dbg !62
  call void @llvm.dbg.value(metadata i32 %16, metadata !64, metadata !DIExpression()), !dbg !47
  br label %17, !dbg !65

17:                                               ; preds = %24, %15
  %.0 = phi i32 [ %16, %15 ], [ %25, %24 ], !dbg !66
  call void @llvm.dbg.value(metadata i32 %.0, metadata !64, metadata !DIExpression()), !dbg !47
  %18 = icmp sge i32 %.0, 0, !dbg !67
  br i1 %18, label %19, label %26, !dbg !69

19:                                               ; preds = %17
  call void @ec_dup_point(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %0), !dbg !70
  call void @ec_add_points(%struct.gcry_mpi_point* %4, %struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %2), !dbg !72
  %20 = call i32 @_gcry_mpi_test_bit(%struct.gcry_mpi* %1, i32 %.0), !dbg !73
  %21 = icmp ne i32 %20, 0, !dbg !73
  br i1 %21, label %22, label %23, !dbg !75

22:                                               ; preds = %19
  call void @point_set(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %4), !dbg !76
  br label %23, !dbg !76

23:                                               ; preds = %22, %19
  br label %24, !dbg !77

24:                                               ; preds = %23
  %25 = add nsw i32 %.0, -1, !dbg !78
  call void @llvm.dbg.value(metadata i32 %25, metadata !64, metadata !DIExpression()), !dbg !47
  br label %17, !dbg !79, !llvm.loop !80

26:                                               ; preds = %17
  br label %39, !dbg !83

27:                                               ; preds = %10, %3
  %28 = sub i32 %5, 1, !dbg !84
  call void @llvm.dbg.value(metadata i32 %28, metadata !64, metadata !DIExpression()), !dbg !47
  br label %29, !dbg !87

29:                                               ; preds = %36, %27
  %.1 = phi i32 [ %28, %27 ], [ %37, %36 ], !dbg !88
  call void @llvm.dbg.value(metadata i32 %.1, metadata !64, metadata !DIExpression()), !dbg !47
  %30 = icmp sge i32 %.1, 0, !dbg !89
  br i1 %30, label %31, label %38, !dbg !91

31:                                               ; preds = %29
  call void @ec_dup_point(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %0), !dbg !92
  %32 = call i32 @_gcry_mpi_test_bit(%struct.gcry_mpi* %1, i32 %.1), !dbg !94
  %33 = icmp ne i32 %32, 0, !dbg !94
  br i1 %33, label %34, label %35, !dbg !96

34:                                               ; preds = %31
  call void @ec_add_points(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %2), !dbg !97
  br label %35, !dbg !97

35:                                               ; preds = %34, %31
  br label %36, !dbg !98

36:                                               ; preds = %35
  %37 = add nsw i32 %.1, -1, !dbg !99
  call void @llvm.dbg.value(metadata i32 %37, metadata !64, metadata !DIExpression()), !dbg !47
  br label %29, !dbg !100, !llvm.loop !101

38:                                               ; preds = %29
  br label %39

39:                                               ; preds = %38, %26
  ret void, !dbg !103
}

; Function Attrs: nofree nosync nounwind readnone speculatable willreturn
declare void @llvm.dbg.declare(metadata, metadata, metadata) #1

; Function Attrs: noinline nounwind uwtable
define internal void @point_init(%struct.gcry_mpi_point* %0) #0 !dbg !104 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %0, metadata !107, metadata !DIExpression()), !dbg !108
  %2 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !109
  call void @fe_init(%struct.gcry_mpi* %2), !dbg !110
  %3 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !111
  call void @fe_init(%struct.gcry_mpi* %3), !dbg !112
  %4 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !113
  call void @fe_init(%struct.gcry_mpi* %4), !dbg !114
  ret void, !dbg !115
}

; Function Attrs: noinline nounwind uwtable
define internal void @ec_dup_point(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %1) #0 !dbg !116 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %0, metadata !119, metadata !DIExpression()), !dbg !120
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %1, metadata !121, metadata !DIExpression()), !dbg !120
  call void @llvm.dbg.value(metadata i32 0, metadata !122, metadata !DIExpression()), !dbg !120
  br label %3, !dbg !123

3:                                                ; preds = %41, %2
  %.0 = phi i32 [ 0, %2 ], [ %42, %41 ], !dbg !125
  call void @llvm.dbg.value(metadata i32 %.0, metadata !122, metadata !DIExpression()), !dbg !120
  %4 = icmp slt i32 %.0, 2, !dbg !126
  br i1 %4, label %5, label %43, !dbg !128

5:                                                ; preds = %3
  %6 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 0, !dbg !129
  %7 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %6, i32 0, i32 4, !dbg !131
  %8 = sext i32 %.0 to i64, !dbg !132
  %9 = getelementptr inbounds [2 x i32], [2 x i32]* %7, i64 0, i64 %8, !dbg !132
  %10 = load i32, i32* %9, align 4, !dbg !132
  call void @llvm.dbg.value(metadata i32 %10, metadata !133, metadata !DIExpression()), !dbg !120
  %11 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 1, !dbg !134
  %12 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %11, i32 0, i32 4, !dbg !135
  %13 = sext i32 %.0 to i64, !dbg !136
  %14 = getelementptr inbounds [2 x i32], [2 x i32]* %12, i64 0, i64 %13, !dbg !136
  %15 = load i32, i32* %14, align 4, !dbg !136
  call void @llvm.dbg.value(metadata i32 %15, metadata !137, metadata !DIExpression()), !dbg !120
  %16 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 2, !dbg !138
  %17 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %16, i32 0, i32 4, !dbg !139
  %18 = sext i32 %.0 to i64, !dbg !140
  %19 = getelementptr inbounds [2 x i32], [2 x i32]* %17, i64 0, i64 %18, !dbg !140
  %20 = load i32, i32* %19, align 4, !dbg !140
  call void @llvm.dbg.value(metadata i32 %20, metadata !141, metadata !DIExpression()), !dbg !120
  %21 = mul i32 %10, %15, !dbg !142
  %22 = add i32 %21, %20, !dbg !143
  %23 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !144
  %24 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %23, i32 0, i32 4, !dbg !145
  %25 = sext i32 %.0 to i64, !dbg !146
  %26 = getelementptr inbounds [2 x i32], [2 x i32]* %24, i64 0, i64 %25, !dbg !146
  store i32 %22, i32* %26, align 4, !dbg !147
  %27 = mul i32 %15, %15, !dbg !148
  %28 = mul i32 %10, %10, !dbg !149
  %29 = add i32 %27, %28, !dbg !150
  %30 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !151
  %31 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %30, i32 0, i32 4, !dbg !152
  %32 = sext i32 %.0 to i64, !dbg !153
  %33 = getelementptr inbounds [2 x i32], [2 x i32]* %31, i64 0, i64 %32, !dbg !153
  store i32 %29, i32* %33, align 4, !dbg !154
  %34 = mul i32 %20, %20, !dbg !155
  %35 = mul i32 3, %10, !dbg !156
  %36 = add i32 %34, %35, !dbg !157
  %37 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !158
  %38 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %37, i32 0, i32 4, !dbg !159
  %39 = sext i32 %.0 to i64, !dbg !160
  %40 = getelementptr inbounds [2 x i32], [2 x i32]* %38, i64 0, i64 %39, !dbg !160
  store i32 %36, i32* %40, align 4, !dbg !161
  br label %41, !dbg !162

41:                                               ; preds = %5
  %42 = add nsw i32 %.0, 1, !dbg !163
  call void @llvm.dbg.value(metadata i32 %42, metadata !122, metadata !DIExpression()), !dbg !120
  br label %3, !dbg !164, !llvm.loop !165

43:                                               ; preds = %3
  %44 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !167
  %45 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %44, i32 0, i32 1, !dbg !168
  store i32 2, i32* %45, align 4, !dbg !169
  %46 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !170
  %47 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %46, i32 0, i32 1, !dbg !171
  store i32 2, i32* %47, align 4, !dbg !172
  %48 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !173
  %49 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %48, i32 0, i32 1, !dbg !174
  store i32 2, i32* %49, align 4, !dbg !175
  ret void, !dbg !176
}

; Function Attrs: noinline nounwind uwtable
define internal void @ec_add_points(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %1, %struct.gcry_mpi_point* %2) #0 !dbg !177 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %0, metadata !180, metadata !DIExpression()), !dbg !181
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %1, metadata !182, metadata !DIExpression()), !dbg !181
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %2, metadata !183, metadata !DIExpression()), !dbg !181
  call void @llvm.dbg.value(metadata i32 0, metadata !184, metadata !DIExpression()), !dbg !181
  br label %4, !dbg !185

4:                                                ; preds = %76, %3
  %.0 = phi i32 [ 0, %3 ], [ %77, %76 ], !dbg !187
  call void @llvm.dbg.value(metadata i32 %.0, metadata !184, metadata !DIExpression()), !dbg !181
  %5 = icmp slt i32 %.0, 2, !dbg !188
  br i1 %5, label %6, label %78, !dbg !190

6:                                                ; preds = %4
  %7 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 0, !dbg !191
  %8 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %7, i32 0, i32 4, !dbg !193
  %9 = sext i32 %.0 to i64, !dbg !194
  %10 = getelementptr inbounds [2 x i32], [2 x i32]* %8, i64 0, i64 %9, !dbg !194
  %11 = load i32, i32* %10, align 4, !dbg !194
  %12 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %2, i32 0, i32 1, !dbg !195
  %13 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %12, i32 0, i32 4, !dbg !196
  %14 = sext i32 %.0 to i64, !dbg !197
  %15 = getelementptr inbounds [2 x i32], [2 x i32]* %13, i64 0, i64 %14, !dbg !197
  %16 = load i32, i32* %15, align 4, !dbg !197
  %17 = mul i32 %11, %16, !dbg !198
  %18 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 1, !dbg !199
  %19 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %18, i32 0, i32 4, !dbg !200
  %20 = sext i32 %.0 to i64, !dbg !201
  %21 = getelementptr inbounds [2 x i32], [2 x i32]* %19, i64 0, i64 %20, !dbg !201
  %22 = load i32, i32* %21, align 4, !dbg !201
  %23 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %2, i32 0, i32 0, !dbg !202
  %24 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %23, i32 0, i32 4, !dbg !203
  %25 = sext i32 %.0 to i64, !dbg !204
  %26 = getelementptr inbounds [2 x i32], [2 x i32]* %24, i64 0, i64 %25, !dbg !204
  %27 = load i32, i32* %26, align 4, !dbg !204
  %28 = mul i32 %22, %27, !dbg !205
  %29 = add i32 %17, %28, !dbg !206
  %30 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !207
  %31 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %30, i32 0, i32 4, !dbg !208
  %32 = sext i32 %.0 to i64, !dbg !209
  %33 = getelementptr inbounds [2 x i32], [2 x i32]* %31, i64 0, i64 %32, !dbg !209
  store i32 %29, i32* %33, align 4, !dbg !210
  %34 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 1, !dbg !211
  %35 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %34, i32 0, i32 4, !dbg !212
  %36 = sext i32 %.0 to i64, !dbg !213
  %37 = getelementptr inbounds [2 x i32], [2 x i32]* %35, i64 0, i64 %36, !dbg !213
  %38 = load i32, i32* %37, align 4, !dbg !213
  %39 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %2, i32 0, i32 1, !dbg !214
  %40 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %39, i32 0, i32 4, !dbg !215
  %41 = sext i32 %.0 to i64, !dbg !216
  %42 = getelementptr inbounds [2 x i32], [2 x i32]* %40, i64 0, i64 %41, !dbg !216
  %43 = load i32, i32* %42, align 4, !dbg !216
  %44 = mul i32 %38, %43, !dbg !217
  %45 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 0, !dbg !218
  %46 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %45, i32 0, i32 4, !dbg !219
  %47 = sext i32 %.0 to i64, !dbg !220
  %48 = getelementptr inbounds [2 x i32], [2 x i32]* %46, i64 0, i64 %47, !dbg !220
  %49 = load i32, i32* %48, align 4, !dbg !220
  %50 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %2, i32 0, i32 0, !dbg !221
  %51 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %50, i32 0, i32 4, !dbg !222
  %52 = sext i32 %.0 to i64, !dbg !223
  %53 = getelementptr inbounds [2 x i32], [2 x i32]* %51, i64 0, i64 %52, !dbg !223
  %54 = load i32, i32* %53, align 4, !dbg !223
  %55 = mul i32 %49, %54, !dbg !224
  %56 = add i32 %44, %55, !dbg !225
  %57 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !226
  %58 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %57, i32 0, i32 4, !dbg !227
  %59 = sext i32 %.0 to i64, !dbg !228
  %60 = getelementptr inbounds [2 x i32], [2 x i32]* %58, i64 0, i64 %59, !dbg !228
  store i32 %56, i32* %60, align 4, !dbg !229
  %61 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 2, !dbg !230
  %62 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %61, i32 0, i32 4, !dbg !231
  %63 = sext i32 %.0 to i64, !dbg !232
  %64 = getelementptr inbounds [2 x i32], [2 x i32]* %62, i64 0, i64 %63, !dbg !232
  %65 = load i32, i32* %64, align 4, !dbg !232
  %66 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %2, i32 0, i32 2, !dbg !233
  %67 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %66, i32 0, i32 4, !dbg !234
  %68 = sext i32 %.0 to i64, !dbg !235
  %69 = getelementptr inbounds [2 x i32], [2 x i32]* %67, i64 0, i64 %68, !dbg !235
  %70 = load i32, i32* %69, align 4, !dbg !235
  %71 = mul i32 %65, %70, !dbg !236
  %72 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !237
  %73 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %72, i32 0, i32 4, !dbg !238
  %74 = sext i32 %.0 to i64, !dbg !239
  %75 = getelementptr inbounds [2 x i32], [2 x i32]* %73, i64 0, i64 %74, !dbg !239
  store i32 %71, i32* %75, align 4, !dbg !240
  br label %76, !dbg !241

76:                                               ; preds = %6
  %77 = add nsw i32 %.0, 1, !dbg !242
  call void @llvm.dbg.value(metadata i32 %77, metadata !184, metadata !DIExpression()), !dbg !181
  br label %4, !dbg !243, !llvm.loop !244

78:                                               ; preds = %4
  %79 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !246
  %80 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %79, i32 0, i32 1, !dbg !247
  store i32 2, i32* %80, align 4, !dbg !248
  %81 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !249
  %82 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %81, i32 0, i32 1, !dbg !250
  store i32 2, i32* %82, align 4, !dbg !251
  %83 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !252
  %84 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %83, i32 0, i32 1, !dbg !253
  store i32 2, i32* %84, align 4, !dbg !254
  ret void, !dbg !255
}

; Function Attrs: noinline nounwind uwtable
define internal void @point_set(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %1) #0 !dbg !256 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %0, metadata !257, metadata !DIExpression()), !dbg !258
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %1, metadata !259, metadata !DIExpression()), !dbg !258
  call void @llvm.dbg.value(metadata i32 0, metadata !260, metadata !DIExpression()), !dbg !258
  br label %3, !dbg !261

3:                                                ; preds = %33, %2
  %.0 = phi i32 [ 0, %2 ], [ %34, %33 ], !dbg !263
  call void @llvm.dbg.value(metadata i32 %.0, metadata !260, metadata !DIExpression()), !dbg !258
  %4 = icmp slt i32 %.0, 2, !dbg !264
  br i1 %4, label %5, label %35, !dbg !266

5:                                                ; preds = %3
  %6 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 0, !dbg !267
  %7 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %6, i32 0, i32 4, !dbg !269
  %8 = sext i32 %.0 to i64, !dbg !270
  %9 = getelementptr inbounds [2 x i32], [2 x i32]* %7, i64 0, i64 %8, !dbg !270
  %10 = load i32, i32* %9, align 4, !dbg !270
  %11 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !271
  %12 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %11, i32 0, i32 4, !dbg !272
  %13 = sext i32 %.0 to i64, !dbg !273
  %14 = getelementptr inbounds [2 x i32], [2 x i32]* %12, i64 0, i64 %13, !dbg !273
  store i32 %10, i32* %14, align 4, !dbg !274
  %15 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 1, !dbg !275
  %16 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %15, i32 0, i32 4, !dbg !276
  %17 = sext i32 %.0 to i64, !dbg !277
  %18 = getelementptr inbounds [2 x i32], [2 x i32]* %16, i64 0, i64 %17, !dbg !277
  %19 = load i32, i32* %18, align 4, !dbg !277
  %20 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !278
  %21 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %20, i32 0, i32 4, !dbg !279
  %22 = sext i32 %.0 to i64, !dbg !280
  %23 = getelementptr inbounds [2 x i32], [2 x i32]* %21, i64 0, i64 %22, !dbg !280
  store i32 %19, i32* %23, align 4, !dbg !281
  %24 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 2, !dbg !282
  %25 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %24, i32 0, i32 4, !dbg !283
  %26 = sext i32 %.0 to i64, !dbg !284
  %27 = getelementptr inbounds [2 x i32], [2 x i32]* %25, i64 0, i64 %26, !dbg !284
  %28 = load i32, i32* %27, align 4, !dbg !284
  %29 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !285
  %30 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %29, i32 0, i32 4, !dbg !286
  %31 = sext i32 %.0 to i64, !dbg !287
  %32 = getelementptr inbounds [2 x i32], [2 x i32]* %30, i64 0, i64 %31, !dbg !287
  store i32 %28, i32* %32, align 4, !dbg !288
  br label %33, !dbg !289

33:                                               ; preds = %5
  %34 = add nsw i32 %.0, 1, !dbg !290
  call void @llvm.dbg.value(metadata i32 %34, metadata !260, metadata !DIExpression()), !dbg !258
  br label %3, !dbg !291, !llvm.loop !292

35:                                               ; preds = %3
  %36 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 0, !dbg !294
  %37 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %36, i32 0, i32 1, !dbg !295
  %38 = load i32, i32* %37, align 4, !dbg !295
  %39 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !296
  %40 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %39, i32 0, i32 1, !dbg !297
  store i32 %38, i32* %40, align 4, !dbg !298
  %41 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 1, !dbg !299
  %42 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %41, i32 0, i32 1, !dbg !300
  %43 = load i32, i32* %42, align 4, !dbg !300
  %44 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !301
  %45 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %44, i32 0, i32 1, !dbg !302
  store i32 %43, i32* %45, align 4, !dbg !303
  %46 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 2, !dbg !304
  %47 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %46, i32 0, i32 1, !dbg !305
  %48 = load i32, i32* %47, align 4, !dbg !305
  %49 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !306
  %50 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %49, i32 0, i32 1, !dbg !307
  store i32 %48, i32* %50, align 4, !dbg !308
  ret void, !dbg !309
}

; Function Attrs: noinline nounwind uwtable
define internal void @fe_init(%struct.gcry_mpi* %0) #0 !dbg !310 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %0, metadata !313, metadata !DIExpression()), !dbg !314
  %2 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 0, !dbg !315
  store i32 2, i32* %2, align 4, !dbg !316
  %3 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !317
  store i32 2, i32* %3, align 4, !dbg !318
  %4 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 2, !dbg !319
  store i32 0, i32* %4, align 4, !dbg !320
  %5 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 3, !dbg !321
  store i32 0, i32* %5, align 4, !dbg !322
  ret void, !dbg !323
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @ec_mul_point_182(%struct.gcry_mpi_point* %0, %struct.gcry_mpi* %1, %struct.gcry_mpi_point* %2) #0 !dbg !324 {
  %4 = alloca %struct.gcry_mpi_point, align 4
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %0, metadata !325, metadata !DIExpression()), !dbg !326
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %1, metadata !327, metadata !DIExpression()), !dbg !326
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %2, metadata !328, metadata !DIExpression()), !dbg !326
  %5 = call i32 @_gcry_mpi_get_nbits(%struct.gcry_mpi* %1), !dbg !329
  call void @llvm.dbg.value(metadata i32 %5, metadata !330, metadata !DIExpression()), !dbg !326
  %6 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !331
  call void @_gcry_mpi_set_ui(%struct.gcry_mpi* %6, i64 0), !dbg !331
  %7 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !332
  call void @_gcry_mpi_set_ui(%struct.gcry_mpi* %7, i64 1), !dbg !332
  %8 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !333
  call void @_gcry_mpi_set_ui(%struct.gcry_mpi* %8, i64 1), !dbg !333
  %9 = icmp ne %struct.gcry_mpi* %1, null, !dbg !334
  br i1 %9, label %10, label %25, !dbg !334

10:                                               ; preds = %3
  %11 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 3, !dbg !334
  %12 = load i32, i32* %11, align 4, !dbg !334
  %13 = and i32 %12, 1, !dbg !334
  %14 = icmp ne i32 %13, 0, !dbg !334
  br i1 %14, label %15, label %25, !dbg !336

15:                                               ; preds = %10
  call void @llvm.dbg.declare(metadata %struct.gcry_mpi_point* %4, metadata !337, metadata !DIExpression()), !dbg !339
  call void @point_init(%struct.gcry_mpi_point* %4), !dbg !340
  %16 = sub i32 %5, 1, !dbg !341
  call void @llvm.dbg.value(metadata i32 %16, metadata !343, metadata !DIExpression()), !dbg !326
  br label %17, !dbg !344

17:                                               ; preds = %22, %15
  %.0 = phi i32 [ %16, %15 ], [ %23, %22 ], !dbg !345
  call void @llvm.dbg.value(metadata i32 %.0, metadata !343, metadata !DIExpression()), !dbg !326
  %18 = icmp sge i32 %.0, 0, !dbg !346
  br i1 %18, label %19, label %24, !dbg !348

19:                                               ; preds = %17
  call void @ec_dup_point(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %0), !dbg !349
  call void @ec_add_points(%struct.gcry_mpi_point* %4, %struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %2), !dbg !351
  %20 = call i32 @_gcry_mpi_test_bit(%struct.gcry_mpi* %1, i32 %.0), !dbg !352
  %21 = sext i32 %20 to i64, !dbg !352
  call void @point_swap_cond(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %4, i64 %21), !dbg !353
  br label %22, !dbg !354

22:                                               ; preds = %19
  %23 = add nsw i32 %.0, -1, !dbg !355
  call void @llvm.dbg.value(metadata i32 %23, metadata !343, metadata !DIExpression()), !dbg !326
  br label %17, !dbg !356, !llvm.loop !357

24:                                               ; preds = %17
  br label %37, !dbg !359

25:                                               ; preds = %10, %3
  %26 = sub i32 %5, 1, !dbg !360
  call void @llvm.dbg.value(metadata i32 %26, metadata !343, metadata !DIExpression()), !dbg !326
  br label %27, !dbg !363

27:                                               ; preds = %34, %25
  %.1 = phi i32 [ %26, %25 ], [ %35, %34 ], !dbg !364
  call void @llvm.dbg.value(metadata i32 %.1, metadata !343, metadata !DIExpression()), !dbg !326
  %28 = icmp sge i32 %.1, 0, !dbg !365
  br i1 %28, label %29, label %36, !dbg !367

29:                                               ; preds = %27
  call void @ec_dup_point(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %0), !dbg !368
  %30 = call i32 @_gcry_mpi_test_bit(%struct.gcry_mpi* %1, i32 %.1), !dbg !370
  %31 = icmp ne i32 %30, 0, !dbg !370
  br i1 %31, label %32, label %33, !dbg !372

32:                                               ; preds = %29
  call void @ec_add_points(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %2), !dbg !373
  br label %33, !dbg !373

33:                                               ; preds = %32, %29
  br label %34, !dbg !374

34:                                               ; preds = %33
  %35 = add nsw i32 %.1, -1, !dbg !375
  call void @llvm.dbg.value(metadata i32 %35, metadata !343, metadata !DIExpression()), !dbg !326
  br label %27, !dbg !376, !llvm.loop !377

36:                                               ; preds = %27
  br label %37

37:                                               ; preds = %36, %24
  ret void, !dbg !379
}

; Function Attrs: noinline nounwind uwtable
define internal void @point_swap_cond(%struct.gcry_mpi_point* %0, %struct.gcry_mpi_point* %1, i64 %2) #0 !dbg !380 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %0, metadata !384, metadata !DIExpression()), !dbg !385
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %1, metadata !386, metadata !DIExpression()), !dbg !385
  call void @llvm.dbg.value(metadata i64 %2, metadata !387, metadata !DIExpression()), !dbg !385
  %4 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !388
  %5 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 0, !dbg !388
  call void @_gcry_mpi_swap_cond(%struct.gcry_mpi* %4, %struct.gcry_mpi* %5, i64 %2), !dbg !388
  %6 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !389
  %7 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 1, !dbg !389
  call void @_gcry_mpi_swap_cond(%struct.gcry_mpi* %6, %struct.gcry_mpi* %7, i64 %2), !dbg !389
  %8 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !390
  %9 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %1, i32 0, i32 2, !dbg !390
  call void @_gcry_mpi_swap_cond(%struct.gcry_mpi* %8, %struct.gcry_mpi* %9, i64 %2), !dbg !390
  ret void, !dbg !391
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @_gcry_mpi_normalize(%struct.gcry_mpi* %0) #0 !dbg !392 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %0, metadata !404, metadata !DIExpression()), !dbg !405
  %2 = icmp ne %struct.gcry_mpi* %0, null, !dbg !406
  br i1 %2, label %3, label %9, !dbg !406

3:                                                ; preds = %1
  %4 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 3, !dbg !406
  %5 = load i32, i32* %4, align 4, !dbg !406
  %6 = and i32 %5, 4, !dbg !406
  %7 = icmp ne i32 %6, 0, !dbg !406
  br i1 %7, label %8, label %9, !dbg !408

8:                                                ; preds = %3
  br label %31, !dbg !409

9:                                                ; preds = %3, %1
  br label %10, !dbg !410

10:                                               ; preds = %27, %9
  %11 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !411
  %12 = load i32, i32* %11, align 4, !dbg !411
  %13 = icmp ne i32 %12, 0, !dbg !414
  br i1 %13, label %14, label %24, !dbg !415

14:                                               ; preds = %10
  %15 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 4, !dbg !416
  %16 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !417
  %17 = load i32, i32* %16, align 4, !dbg !417
  %18 = sub nsw i32 %17, 1, !dbg !418
  %19 = sext i32 %18 to i64, !dbg !419
  %20 = getelementptr inbounds [2 x i32], [2 x i32]* %15, i64 0, i64 %19, !dbg !419
  %21 = load i32, i32* %20, align 4, !dbg !419
  %22 = icmp ne i32 %21, 0, !dbg !420
  %23 = xor i1 %22, true, !dbg !420
  br label %24

24:                                               ; preds = %14, %10
  %25 = phi i1 [ false, %10 ], [ %23, %14 ], !dbg !421
  br i1 %25, label %26, label %31, !dbg !422

26:                                               ; preds = %24
  br label %27, !dbg !422

27:                                               ; preds = %26
  %28 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !423
  %29 = load i32, i32* %28, align 4, !dbg !424
  %30 = add nsw i32 %29, -1, !dbg !424
  store i32 %30, i32* %28, align 4, !dbg !424
  br label %10, !dbg !425, !llvm.loop !426

31:                                               ; preds = %24, %8
  ret void, !dbg !428
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @_gcry_mpi_get_nbits(%struct.gcry_mpi* %0) #0 !dbg !429 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %0, metadata !432, metadata !DIExpression()), !dbg !433
  %2 = icmp ne %struct.gcry_mpi* %0, null, !dbg !434
  br i1 %2, label %3, label %11, !dbg !434

3:                                                ; preds = %1
  %4 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 3, !dbg !434
  %5 = load i32, i32* %4, align 4, !dbg !434
  %6 = and i32 %5, 4, !dbg !434
  %7 = icmp ne i32 %6, 0, !dbg !434
  br i1 %7, label %8, label %11, !dbg !436

8:                                                ; preds = %3
  %9 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 2, !dbg !437
  %10 = load i32, i32* %9, align 4, !dbg !437
  br label %36, !dbg !439

11:                                               ; preds = %3, %1
  call void @_gcry_mpi_normalize(%struct.gcry_mpi* %0), !dbg !440
  %12 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !441
  %13 = load i32, i32* %12, align 4, !dbg !441
  %14 = icmp ne i32 %13, 0, !dbg !443
  br i1 %14, label %15, label %34, !dbg !444

15:                                               ; preds = %11
  %16 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 4, !dbg !445
  %17 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !447
  %18 = load i32, i32* %17, align 4, !dbg !447
  %19 = sub nsw i32 %18, 1, !dbg !448
  %20 = sext i32 %19 to i64, !dbg !449
  %21 = getelementptr inbounds [2 x i32], [2 x i32]* %16, i64 0, i64 %20, !dbg !449
  %22 = load i32, i32* %21, align 4, !dbg !449
  call void @llvm.dbg.value(metadata i32 %22, metadata !450, metadata !DIExpression()), !dbg !451
  %23 = icmp ne i32 %22, 0, !dbg !452
  br i1 %23, label %24, label %26, !dbg !454

24:                                               ; preds = %15
  %25 = call i32 @toy_clz(i32 %22), !dbg !455
  call void @llvm.dbg.value(metadata i32 %25, metadata !456, metadata !DIExpression()), !dbg !433
  br label %27, !dbg !455

26:                                               ; preds = %15
  call void @llvm.dbg.value(metadata i32 32, metadata !456, metadata !DIExpression()), !dbg !433
  br label %27

27:                                               ; preds = %26, %24
  %.01 = phi i32 [ %25, %24 ], [ 32, %26 ], !dbg !457
  call void @llvm.dbg.value(metadata i32 %.01, metadata !456, metadata !DIExpression()), !dbg !433
  %28 = sub i32 32, %.01, !dbg !458
  %29 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !459
  %30 = load i32, i32* %29, align 4, !dbg !459
  %31 = sub nsw i32 %30, 1, !dbg !460
  %32 = mul nsw i32 %31, 32, !dbg !461
  %33 = add i32 %28, %32, !dbg !462
  call void @llvm.dbg.value(metadata i32 %33, metadata !456, metadata !DIExpression()), !dbg !433
  br label %35, !dbg !463

34:                                               ; preds = %11
  call void @llvm.dbg.value(metadata i32 0, metadata !456, metadata !DIExpression()), !dbg !433
  br label %35

35:                                               ; preds = %34, %27
  %.1 = phi i32 [ %33, %27 ], [ 0, %34 ], !dbg !464
  call void @llvm.dbg.value(metadata i32 %.1, metadata !456, metadata !DIExpression()), !dbg !433
  br label %36, !dbg !465

36:                                               ; preds = %35, %8
  %.0 = phi i32 [ %10, %8 ], [ %.1, %35 ], !dbg !433
  ret i32 %.0, !dbg !466
}

; Function Attrs: noinline nounwind uwtable
define internal i32 @toy_clz(i32 %0) #0 !dbg !467 {
  call void @llvm.dbg.value(metadata i32 %0, metadata !470, metadata !DIExpression()), !dbg !471
  call void @llvm.dbg.value(metadata i32 0, metadata !472, metadata !DIExpression()), !dbg !471
  %2 = icmp ule i32 %0, 2147483647, !dbg !473
  %3 = zext i1 %2 to i32, !dbg !473
  %4 = add i32 0, %3, !dbg !474
  call void @llvm.dbg.value(metadata i32 %4, metadata !472, metadata !DIExpression()), !dbg !471
  %5 = icmp ult i32 %0, 1073741824, !dbg !475
  %6 = zext i1 %5 to i32, !dbg !475
  %7 = add i32 %4, %6, !dbg !476
  call void @llvm.dbg.value(metadata i32 %7, metadata !472, metadata !DIExpression()), !dbg !471
  %8 = icmp ult i32 %0, 536870912, !dbg !477
  %9 = zext i1 %8 to i32, !dbg !477
  %10 = add i32 %7, %9, !dbg !478
  call void @llvm.dbg.value(metadata i32 %10, metadata !472, metadata !DIExpression()), !dbg !471
  %11 = icmp ult i32 %0, 268435456, !dbg !479
  %12 = zext i1 %11 to i32, !dbg !479
  %13 = add i32 %10, %12, !dbg !480
  call void @llvm.dbg.value(metadata i32 %13, metadata !472, metadata !DIExpression()), !dbg !471
  %14 = icmp ult i32 %0, 134217728, !dbg !481
  %15 = zext i1 %14 to i32, !dbg !481
  %16 = add i32 %13, %15, !dbg !482
  call void @llvm.dbg.value(metadata i32 %16, metadata !472, metadata !DIExpression()), !dbg !471
  %17 = icmp ult i32 %0, 67108864, !dbg !483
  %18 = zext i1 %17 to i32, !dbg !483
  %19 = add i32 %16, %18, !dbg !484
  call void @llvm.dbg.value(metadata i32 %19, metadata !472, metadata !DIExpression()), !dbg !471
  %20 = icmp ult i32 %0, 33554432, !dbg !485
  %21 = zext i1 %20 to i32, !dbg !485
  %22 = add i32 %19, %21, !dbg !486
  call void @llvm.dbg.value(metadata i32 %22, metadata !472, metadata !DIExpression()), !dbg !471
  %23 = icmp ult i32 %0, 16777216, !dbg !487
  %24 = zext i1 %23 to i32, !dbg !487
  %25 = add i32 %22, %24, !dbg !488
  call void @llvm.dbg.value(metadata i32 %25, metadata !472, metadata !DIExpression()), !dbg !471
  %26 = icmp ult i32 %0, 8388608, !dbg !489
  %27 = zext i1 %26 to i32, !dbg !489
  %28 = add i32 %25, %27, !dbg !490
  call void @llvm.dbg.value(metadata i32 %28, metadata !472, metadata !DIExpression()), !dbg !471
  %29 = icmp ult i32 %0, 4194304, !dbg !491
  %30 = zext i1 %29 to i32, !dbg !491
  %31 = add i32 %28, %30, !dbg !492
  call void @llvm.dbg.value(metadata i32 %31, metadata !472, metadata !DIExpression()), !dbg !471
  %32 = icmp ult i32 %0, 2097152, !dbg !493
  %33 = zext i1 %32 to i32, !dbg !493
  %34 = add i32 %31, %33, !dbg !494
  call void @llvm.dbg.value(metadata i32 %34, metadata !472, metadata !DIExpression()), !dbg !471
  %35 = icmp ult i32 %0, 1048576, !dbg !495
  %36 = zext i1 %35 to i32, !dbg !495
  %37 = add i32 %34, %36, !dbg !496
  call void @llvm.dbg.value(metadata i32 %37, metadata !472, metadata !DIExpression()), !dbg !471
  %38 = icmp ult i32 %0, 524288, !dbg !497
  %39 = zext i1 %38 to i32, !dbg !497
  %40 = add i32 %37, %39, !dbg !498
  call void @llvm.dbg.value(metadata i32 %40, metadata !472, metadata !DIExpression()), !dbg !471
  %41 = icmp ult i32 %0, 262144, !dbg !499
  %42 = zext i1 %41 to i32, !dbg !499
  %43 = add i32 %40, %42, !dbg !500
  call void @llvm.dbg.value(metadata i32 %43, metadata !472, metadata !DIExpression()), !dbg !471
  %44 = icmp ult i32 %0, 131072, !dbg !501
  %45 = zext i1 %44 to i32, !dbg !501
  %46 = add i32 %43, %45, !dbg !502
  call void @llvm.dbg.value(metadata i32 %46, metadata !472, metadata !DIExpression()), !dbg !471
  %47 = icmp ult i32 %0, 65536, !dbg !503
  %48 = zext i1 %47 to i32, !dbg !503
  %49 = add i32 %46, %48, !dbg !504
  call void @llvm.dbg.value(metadata i32 %49, metadata !472, metadata !DIExpression()), !dbg !471
  %50 = icmp ult i32 %0, 32768, !dbg !505
  %51 = zext i1 %50 to i32, !dbg !505
  %52 = add i32 %49, %51, !dbg !506
  call void @llvm.dbg.value(metadata i32 %52, metadata !472, metadata !DIExpression()), !dbg !471
  %53 = icmp ult i32 %0, 16384, !dbg !507
  %54 = zext i1 %53 to i32, !dbg !507
  %55 = add i32 %52, %54, !dbg !508
  call void @llvm.dbg.value(metadata i32 %55, metadata !472, metadata !DIExpression()), !dbg !471
  %56 = icmp ult i32 %0, 8192, !dbg !509
  %57 = zext i1 %56 to i32, !dbg !509
  %58 = add i32 %55, %57, !dbg !510
  call void @llvm.dbg.value(metadata i32 %58, metadata !472, metadata !DIExpression()), !dbg !471
  %59 = icmp ult i32 %0, 4096, !dbg !511
  %60 = zext i1 %59 to i32, !dbg !511
  %61 = add i32 %58, %60, !dbg !512
  call void @llvm.dbg.value(metadata i32 %61, metadata !472, metadata !DIExpression()), !dbg !471
  %62 = icmp ult i32 %0, 2048, !dbg !513
  %63 = zext i1 %62 to i32, !dbg !513
  %64 = add i32 %61, %63, !dbg !514
  call void @llvm.dbg.value(metadata i32 %64, metadata !472, metadata !DIExpression()), !dbg !471
  %65 = icmp ult i32 %0, 1024, !dbg !515
  %66 = zext i1 %65 to i32, !dbg !515
  %67 = add i32 %64, %66, !dbg !516
  call void @llvm.dbg.value(metadata i32 %67, metadata !472, metadata !DIExpression()), !dbg !471
  %68 = icmp ult i32 %0, 512, !dbg !517
  %69 = zext i1 %68 to i32, !dbg !517
  %70 = add i32 %67, %69, !dbg !518
  call void @llvm.dbg.value(metadata i32 %70, metadata !472, metadata !DIExpression()), !dbg !471
  %71 = icmp ult i32 %0, 256, !dbg !519
  %72 = zext i1 %71 to i32, !dbg !519
  %73 = add i32 %70, %72, !dbg !520
  call void @llvm.dbg.value(metadata i32 %73, metadata !472, metadata !DIExpression()), !dbg !471
  %74 = icmp ult i32 %0, 128, !dbg !521
  %75 = zext i1 %74 to i32, !dbg !521
  %76 = add i32 %73, %75, !dbg !522
  call void @llvm.dbg.value(metadata i32 %76, metadata !472, metadata !DIExpression()), !dbg !471
  %77 = icmp ult i32 %0, 64, !dbg !523
  %78 = zext i1 %77 to i32, !dbg !523
  %79 = add i32 %76, %78, !dbg !524
  call void @llvm.dbg.value(metadata i32 %79, metadata !472, metadata !DIExpression()), !dbg !471
  %80 = icmp ult i32 %0, 32, !dbg !525
  %81 = zext i1 %80 to i32, !dbg !525
  %82 = add i32 %79, %81, !dbg !526
  call void @llvm.dbg.value(metadata i32 %82, metadata !472, metadata !DIExpression()), !dbg !471
  %83 = icmp ult i32 %0, 16, !dbg !527
  %84 = zext i1 %83 to i32, !dbg !527
  %85 = add i32 %82, %84, !dbg !528
  call void @llvm.dbg.value(metadata i32 %85, metadata !472, metadata !DIExpression()), !dbg !471
  %86 = icmp ult i32 %0, 8, !dbg !529
  %87 = zext i1 %86 to i32, !dbg !529
  %88 = add i32 %85, %87, !dbg !530
  call void @llvm.dbg.value(metadata i32 %88, metadata !472, metadata !DIExpression()), !dbg !471
  %89 = icmp ult i32 %0, 4, !dbg !531
  %90 = zext i1 %89 to i32, !dbg !531
  %91 = add i32 %88, %90, !dbg !532
  call void @llvm.dbg.value(metadata i32 %91, metadata !472, metadata !DIExpression()), !dbg !471
  %92 = icmp ult i32 %0, 2, !dbg !533
  %93 = zext i1 %92 to i32, !dbg !533
  %94 = add i32 %91, %93, !dbg !534
  call void @llvm.dbg.value(metadata i32 %94, metadata !472, metadata !DIExpression()), !dbg !471
  ret i32 %94, !dbg !535
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @_gcry_mpi_test_bit(%struct.gcry_mpi* %0, i32 %1) #0 !dbg !536 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %0, metadata !539, metadata !DIExpression()), !dbg !540
  call void @llvm.dbg.value(metadata i32 %1, metadata !541, metadata !DIExpression()), !dbg !540
  %3 = udiv i32 %1, 32, !dbg !542
  call void @llvm.dbg.value(metadata i32 %3, metadata !543, metadata !DIExpression()), !dbg !540
  %4 = urem i32 %1, 32, !dbg !544
  call void @llvm.dbg.value(metadata i32 %4, metadata !545, metadata !DIExpression()), !dbg !540
  %5 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !546
  %6 = load i32, i32* %5, align 4, !dbg !546
  %7 = icmp uge i32 %3, %6, !dbg !548
  br i1 %7, label %8, label %9, !dbg !549

8:                                                ; preds = %2
  br label %19, !dbg !550

9:                                                ; preds = %2
  %10 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 4, !dbg !551
  %11 = zext i32 %3 to i64, !dbg !552
  %12 = getelementptr inbounds [2 x i32], [2 x i32]* %10, i64 0, i64 %11, !dbg !552
  %13 = load i32, i32* %12, align 4, !dbg !552
  call void @llvm.dbg.value(metadata i32 %13, metadata !553, metadata !DIExpression()), !dbg !540
  %14 = shl i32 1, %4, !dbg !554
  %15 = and i32 %13, %14, !dbg !555
  %16 = icmp ne i32 %15, 0, !dbg !556
  %17 = zext i1 %16 to i64, !dbg !556
  %18 = select i1 %16, i32 1, i32 0, !dbg !556
  br label %19, !dbg !557

19:                                               ; preds = %9, %8
  %.0 = phi i32 [ 0, %8 ], [ %18, %9 ], !dbg !540
  ret i32 %.0, !dbg !558
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @_gcry_mpi_set_ui(%struct.gcry_mpi* %0, i64 %1) #0 !dbg !559 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %0, metadata !562, metadata !DIExpression()), !dbg !563
  call void @llvm.dbg.value(metadata i64 %1, metadata !564, metadata !DIExpression()), !dbg !563
  %3 = trunc i64 %1 to i32, !dbg !565
  %4 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 4, !dbg !566
  %5 = getelementptr inbounds [2 x i32], [2 x i32]* %4, i64 0, i64 0, !dbg !567
  store i32 %3, i32* %5, align 4, !dbg !568
  call void @llvm.dbg.value(metadata i32 1, metadata !569, metadata !DIExpression()), !dbg !563
  br label %6, !dbg !570

6:                                                ; preds = %14, %2
  %.0 = phi i32 [ 1, %2 ], [ %15, %14 ], !dbg !572
  call void @llvm.dbg.value(metadata i32 %.0, metadata !569, metadata !DIExpression()), !dbg !563
  %7 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 0, !dbg !573
  %8 = load i32, i32* %7, align 4, !dbg !573
  %9 = icmp slt i32 %.0, %8, !dbg !575
  br i1 %9, label %10, label %16, !dbg !576

10:                                               ; preds = %6
  %11 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 4, !dbg !577
  %12 = sext i32 %.0 to i64, !dbg !578
  %13 = getelementptr inbounds [2 x i32], [2 x i32]* %11, i64 0, i64 %12, !dbg !578
  store i32 0, i32* %13, align 4, !dbg !579
  br label %14, !dbg !578

14:                                               ; preds = %10
  %15 = add nsw i32 %.0, 1, !dbg !580
  call void @llvm.dbg.value(metadata i32 %15, metadata !569, metadata !DIExpression()), !dbg !563
  br label %6, !dbg !581, !llvm.loop !582

16:                                               ; preds = %6
  %17 = icmp ne i64 %1, 0, !dbg !584
  %18 = zext i1 %17 to i64, !dbg !584
  %19 = select i1 %17, i32 1, i32 0, !dbg !584
  %20 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !585
  store i32 %19, i32* %20, align 4, !dbg !586
  %21 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 2, !dbg !587
  store i32 0, i32* %21, align 4, !dbg !588
  %22 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 3, !dbg !589
  store i32 0, i32* %22, align 4, !dbg !590
  ret void, !dbg !591
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @_gcry_mpi_swap_cond(%struct.gcry_mpi* %0, %struct.gcry_mpi* %1, i64 %2) #0 !dbg !592 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %0, metadata !595, metadata !DIExpression()), !dbg !596
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %1, metadata !597, metadata !DIExpression()), !dbg !596
  call void @llvm.dbg.value(metadata i64 %2, metadata !598, metadata !DIExpression()), !dbg !596
  %4 = sub i64 0, %2, !dbg !599
  %5 = trunc i64 %4 to i32, !dbg !600
  call void @llvm.dbg.value(metadata i32 %5, metadata !601, metadata !DIExpression()), !dbg !596
  %6 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 0, !dbg !602
  %7 = load i32, i32* %6, align 4, !dbg !602
  %8 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 0, !dbg !604
  %9 = load i32, i32* %8, align 4, !dbg !604
  %10 = icmp sgt i32 %7, %9, !dbg !605
  br i1 %10, label %11, label %14, !dbg !606

11:                                               ; preds = %3
  %12 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 0, !dbg !607
  %13 = load i32, i32* %12, align 4, !dbg !607
  call void @llvm.dbg.value(metadata i32 %13, metadata !608, metadata !DIExpression()), !dbg !596
  br label %17, !dbg !609

14:                                               ; preds = %3
  %15 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 0, !dbg !610
  %16 = load i32, i32* %15, align 4, !dbg !610
  call void @llvm.dbg.value(metadata i32 %16, metadata !608, metadata !DIExpression()), !dbg !596
  br label %17

17:                                               ; preds = %14, %11
  %.0 = phi i32 [ %13, %11 ], [ %16, %14 ], !dbg !611
  call void @llvm.dbg.value(metadata i32 %.0, metadata !608, metadata !DIExpression()), !dbg !596
  %18 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !612
  %19 = load i32, i32* %18, align 4, !dbg !612
  %20 = icmp sgt i32 %19, %.0, !dbg !614
  br i1 %20, label %25, label %21, !dbg !615

21:                                               ; preds = %17
  %22 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 1, !dbg !616
  %23 = load i32, i32* %22, align 4, !dbg !616
  %24 = icmp sgt i32 %23, %.0, !dbg !617
  br i1 %24, label %25, label %26, !dbg !618

25:                                               ; preds = %21, %17
  call void @log_bug(i8* getelementptr inbounds ([32 x i8], [32 x i8]* @.str, i64 0, i64 0)), !dbg !619
  br label %26, !dbg !619

26:                                               ; preds = %25, %21
  call void @llvm.dbg.value(metadata i32 0, metadata !620, metadata !DIExpression()), !dbg !596
  br label %27, !dbg !621

27:                                               ; preds = %56, %26
  %.01 = phi i32 [ 0, %26 ], [ %57, %56 ], !dbg !623
  call void @llvm.dbg.value(metadata i32 %.01, metadata !620, metadata !DIExpression()), !dbg !596
  %28 = icmp slt i32 %.01, %.0, !dbg !624
  br i1 %28, label %29, label %58, !dbg !626

29:                                               ; preds = %27
  %30 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 4, !dbg !627
  %31 = sext i32 %.01 to i64, !dbg !629
  %32 = getelementptr inbounds [2 x i32], [2 x i32]* %30, i64 0, i64 %31, !dbg !629
  %33 = load i32, i32* %32, align 4, !dbg !629
  %34 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 4, !dbg !630
  %35 = sext i32 %.01 to i64, !dbg !631
  %36 = getelementptr inbounds [2 x i32], [2 x i32]* %34, i64 0, i64 %35, !dbg !631
  %37 = load i32, i32* %36, align 4, !dbg !631
  %38 = xor i32 %33, %37, !dbg !632
  %39 = and i32 %5, %38, !dbg !633
  call void @llvm.dbg.value(metadata i32 %39, metadata !634, metadata !DIExpression()), !dbg !596
  %40 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 4, !dbg !635
  %41 = sext i32 %.01 to i64, !dbg !636
  %42 = getelementptr inbounds [2 x i32], [2 x i32]* %40, i64 0, i64 %41, !dbg !636
  %43 = load i32, i32* %42, align 4, !dbg !636
  %44 = xor i32 %43, %39, !dbg !637
  %45 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 4, !dbg !638
  %46 = sext i32 %.01 to i64, !dbg !639
  %47 = getelementptr inbounds [2 x i32], [2 x i32]* %45, i64 0, i64 %46, !dbg !639
  store i32 %44, i32* %47, align 4, !dbg !640
  %48 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 4, !dbg !641
  %49 = sext i32 %.01 to i64, !dbg !642
  %50 = getelementptr inbounds [2 x i32], [2 x i32]* %48, i64 0, i64 %49, !dbg !642
  %51 = load i32, i32* %50, align 4, !dbg !642
  %52 = xor i32 %51, %39, !dbg !643
  %53 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 4, !dbg !644
  %54 = sext i32 %.01 to i64, !dbg !645
  %55 = getelementptr inbounds [2 x i32], [2 x i32]* %53, i64 0, i64 %54, !dbg !645
  store i32 %52, i32* %55, align 4, !dbg !646
  br label %56, !dbg !647

56:                                               ; preds = %29
  %57 = add nsw i32 %.01, 1, !dbg !648
  call void @llvm.dbg.value(metadata i32 %57, metadata !620, metadata !DIExpression()), !dbg !596
  br label %27, !dbg !649, !llvm.loop !650

58:                                               ; preds = %27
  %59 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !652
  %60 = load i32, i32* %59, align 4, !dbg !652
  %61 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 1, !dbg !653
  %62 = load i32, i32* %61, align 4, !dbg !653
  %63 = xor i32 %60, %62, !dbg !654
  %64 = and i32 %5, %63, !dbg !655
  call void @llvm.dbg.value(metadata i32 %64, metadata !634, metadata !DIExpression()), !dbg !596
  %65 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !656
  %66 = load i32, i32* %65, align 4, !dbg !656
  %67 = xor i32 %66, %64, !dbg !657
  %68 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 1, !dbg !658
  store i32 %67, i32* %68, align 4, !dbg !659
  %69 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 1, !dbg !660
  %70 = load i32, i32* %69, align 4, !dbg !660
  %71 = xor i32 %70, %64, !dbg !661
  %72 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 1, !dbg !662
  store i32 %71, i32* %72, align 4, !dbg !663
  %73 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 2, !dbg !664
  %74 = load i32, i32* %73, align 4, !dbg !664
  %75 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 2, !dbg !665
  %76 = load i32, i32* %75, align 4, !dbg !665
  %77 = xor i32 %74, %76, !dbg !666
  %78 = and i32 %5, %77, !dbg !667
  call void @llvm.dbg.value(metadata i32 %78, metadata !634, metadata !DIExpression()), !dbg !596
  %79 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 2, !dbg !668
  %80 = load i32, i32* %79, align 4, !dbg !668
  %81 = xor i32 %80, %78, !dbg !669
  %82 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %0, i32 0, i32 2, !dbg !670
  store i32 %81, i32* %82, align 4, !dbg !671
  %83 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 2, !dbg !672
  %84 = load i32, i32* %83, align 4, !dbg !672
  %85 = xor i32 %84, %78, !dbg !673
  %86 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 2, !dbg !674
  store i32 %85, i32* %86, align 4, !dbg !675
  ret void, !dbg !676
}

declare dso_local void @log_bug(i8*) #2

; Function Attrs: noinline nounwind uwtable
define dso_local void @mul_wrapper(%struct.gcry_mpi_point* %0, %struct.gcry_mpi* %1, %struct.gcry_mpi_point* %2) #0 !dbg !677 {
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %0, metadata !697, metadata !DIExpression()), !dbg !698
  call void @llvm.dbg.value(metadata %struct.gcry_mpi* %1, metadata !699, metadata !DIExpression()), !dbg !698
  call void @llvm.dbg.value(metadata %struct.gcry_mpi_point* %2, metadata !700, metadata !DIExpression()), !dbg !698
  br label %4, !dbg !701

4:                                                ; preds = %3
  %5 = bitcast %struct.gcry_mpi_point* %0 to i8*, !dbg !702
  %6 = getelementptr inbounds i8, i8* %5, i64 72, !dbg !702
  %7 = bitcast %struct.gcry_mpi* %1 to i8*, !dbg !702
  %8 = icmp ult i8* %6, %7, !dbg !702
  br i1 %8, label %15, label %9, !dbg !702

9:                                                ; preds = %4
  %10 = bitcast %struct.gcry_mpi* %1 to i8*, !dbg !702
  %11 = getelementptr inbounds i8, i8* %10, i64 24, !dbg !702
  %12 = bitcast %struct.gcry_mpi_point* %0 to i8*, !dbg !702
  %13 = icmp ult i8* %11, %12, !dbg !702
  br i1 %13, label %15, label %14, !dbg !705

14:                                               ; preds = %9
  call void @__VERIFIER_assume(i32 0), !dbg !702
  br label %15, !dbg !702

15:                                               ; preds = %14, %9, %4
  br label %16, !dbg !705

16:                                               ; preds = %15
  br label %17, !dbg !706

17:                                               ; preds = %16
  %18 = bitcast %struct.gcry_mpi_point* %2 to i8*, !dbg !707
  %19 = getelementptr inbounds i8, i8* %18, i64 72, !dbg !707
  %20 = bitcast %struct.gcry_mpi* %1 to i8*, !dbg !707
  %21 = icmp ult i8* %19, %20, !dbg !707
  br i1 %21, label %28, label %22, !dbg !707

22:                                               ; preds = %17
  %23 = bitcast %struct.gcry_mpi* %1 to i8*, !dbg !707
  %24 = getelementptr inbounds i8, i8* %23, i64 24, !dbg !707
  %25 = bitcast %struct.gcry_mpi_point* %2 to i8*, !dbg !707
  %26 = icmp ult i8* %24, %25, !dbg !707
  br i1 %26, label %28, label %27, !dbg !710

27:                                               ; preds = %22
  call void @__VERIFIER_assume(i32 0), !dbg !707
  br label %28, !dbg !707

28:                                               ; preds = %27, %22, %17
  br label %29, !dbg !710

29:                                               ; preds = %28
  br label %30, !dbg !711

30:                                               ; preds = %29
  %31 = bitcast %struct.gcry_mpi_point* %0 to i8*, !dbg !712
  %32 = getelementptr inbounds i8, i8* %31, i64 72, !dbg !712
  %33 = bitcast %struct.gcry_mpi_point* %2 to i8*, !dbg !712
  %34 = icmp ult i8* %32, %33, !dbg !712
  br i1 %34, label %41, label %35, !dbg !712

35:                                               ; preds = %30
  %36 = bitcast %struct.gcry_mpi_point* %2 to i8*, !dbg !712
  %37 = getelementptr inbounds i8, i8* %36, i64 72, !dbg !712
  %38 = bitcast %struct.gcry_mpi_point* %0 to i8*, !dbg !712
  %39 = icmp ult i8* %37, %38, !dbg !712
  br i1 %39, label %41, label %40, !dbg !715

40:                                               ; preds = %35
  call void @__VERIFIER_assume(i32 0), !dbg !712
  br label %41, !dbg !712

41:                                               ; preds = %40, %35, %30
  br label %42, !dbg !715

42:                                               ; preds = %41
  %43 = call %struct.smack_value* (%struct.gcry_mpi_point*, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (%struct.gcry_mpi_point*, ...)*)(%struct.gcry_mpi_point* %0), !dbg !716
  call void @public_in(%struct.smack_value* %43), !dbg !717
  %44 = call %struct.smack_value* (%struct.gcry_mpi*, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (%struct.gcry_mpi*, ...)*)(%struct.gcry_mpi* %1), !dbg !718
  call void @public_in(%struct.smack_value* %44), !dbg !719
  %45 = call %struct.smack_value* (%struct.gcry_mpi_point*, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (%struct.gcry_mpi_point*, ...)*)(%struct.gcry_mpi_point* %2), !dbg !720
  call void @public_in(%struct.smack_value* %45), !dbg !721
  %46 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 0, !dbg !722
  %47 = load i32, i32* %46, align 4, !dbg !722
  %48 = call %struct.smack_value* (i32, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i32, ...)*)(i32 %47), !dbg !723
  call void @public_in(%struct.smack_value* %48), !dbg !724
  %49 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 1, !dbg !725
  %50 = load i32, i32* %49, align 4, !dbg !725
  %51 = call %struct.smack_value* (i32, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i32, ...)*)(i32 %50), !dbg !726
  call void @public_in(%struct.smack_value* %51), !dbg !727
  %52 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 2, !dbg !728
  %53 = load i32, i32* %52, align 4, !dbg !728
  %54 = call %struct.smack_value* (i32, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i32, ...)*)(i32 %53), !dbg !729
  call void @public_in(%struct.smack_value* %54), !dbg !730
  %55 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 3, !dbg !731
  %56 = load i32, i32* %55, align 4, !dbg !731
  %57 = call %struct.smack_value* (i32, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i32, ...)*)(i32 %56), !dbg !732
  call void @public_in(%struct.smack_value* %57), !dbg !733
  br label %58, !dbg !734

58:                                               ; preds = %42
  %59 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 0, !dbg !735
  %60 = load i32, i32* %59, align 4, !dbg !735
  %61 = icmp eq i32 %60, 1, !dbg !735
  br i1 %61, label %63, label %62, !dbg !738

62:                                               ; preds = %58
  call void @__VERIFIER_assume(i32 0), !dbg !735
  br label %63, !dbg !735

63:                                               ; preds = %62, %58
  br label %64, !dbg !738

64:                                               ; preds = %63
  br label %65, !dbg !739

65:                                               ; preds = %64
  %66 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 1, !dbg !740
  %67 = load i32, i32* %66, align 4, !dbg !740
  %68 = icmp eq i32 %67, 1, !dbg !740
  br i1 %68, label %70, label %69, !dbg !743

69:                                               ; preds = %65
  call void @__VERIFIER_assume(i32 0), !dbg !740
  br label %70, !dbg !740

70:                                               ; preds = %69, %65
  br label %71, !dbg !743

71:                                               ; preds = %70
  br label %72, !dbg !744

72:                                               ; preds = %71
  %73 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 3, !dbg !745
  %74 = load i32, i32* %73, align 4, !dbg !745
  %75 = icmp eq i32 %74, 1, !dbg !745
  br i1 %75, label %77, label %76, !dbg !748

76:                                               ; preds = %72
  call void @__VERIFIER_assume(i32 0), !dbg !745
  br label %77, !dbg !745

77:                                               ; preds = %76, %72
  br label %78, !dbg !748

78:                                               ; preds = %77
  br label %79, !dbg !749

79:                                               ; preds = %78
  %80 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 4, !dbg !750
  %81 = getelementptr inbounds [2 x i32], [2 x i32]* %80, i64 0, i64 0, !dbg !750
  %82 = load i32, i32* %81, align 4, !dbg !750
  %83 = icmp uge i32 %82, 1073741824, !dbg !750
  br i1 %83, label %85, label %84, !dbg !753

84:                                               ; preds = %79
  call void @__VERIFIER_assume(i32 0), !dbg !750
  br label %85, !dbg !750

85:                                               ; preds = %84, %79
  br label %86, !dbg !753

86:                                               ; preds = %85
  br label %87, !dbg !754

87:                                               ; preds = %86
  %88 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %1, i32 0, i32 4, !dbg !755
  %89 = getelementptr inbounds [2 x i32], [2 x i32]* %88, i64 0, i64 0, !dbg !755
  %90 = load i32, i32* %89, align 4, !dbg !755
  %91 = icmp ule i32 %90, 2147483647, !dbg !755
  br i1 %91, label %93, label %92, !dbg !758

92:                                               ; preds = %87
  call void @__VERIFIER_assume(i32 0), !dbg !755
  br label %93, !dbg !755

93:                                               ; preds = %92, %87
  br label %94, !dbg !758

94:                                               ; preds = %93
  %95 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %2, i32 0, i32 0, !dbg !759
  %96 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %95, i32 0, i32 4, !dbg !760
  %97 = getelementptr inbounds [2 x i32], [2 x i32]* %96, i64 0, i64 0, !dbg !761
  %98 = bitcast i32* %97 to i8*, !dbg !761
  %99 = call %struct.smack_value* @__SMACK_values(i8* %98, i32 2), !dbg !762
  call void @public_in(%struct.smack_value* %99), !dbg !763
  %100 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %2, i32 0, i32 1, !dbg !764
  %101 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %100, i32 0, i32 4, !dbg !765
  %102 = getelementptr inbounds [2 x i32], [2 x i32]* %101, i64 0, i64 0, !dbg !766
  %103 = bitcast i32* %102 to i8*, !dbg !766
  %104 = call %struct.smack_value* @__SMACK_values(i8* %103, i32 2), !dbg !767
  call void @public_in(%struct.smack_value* %104), !dbg !768
  %105 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %2, i32 0, i32 2, !dbg !769
  %106 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %105, i32 0, i32 4, !dbg !770
  %107 = getelementptr inbounds [2 x i32], [2 x i32]* %106, i64 0, i64 0, !dbg !771
  %108 = bitcast i32* %107 to i8*, !dbg !771
  %109 = call %struct.smack_value* @__SMACK_values(i8* %108, i32 2), !dbg !772
  call void @public_in(%struct.smack_value* %109), !dbg !773
  %110 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !774
  %111 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %110, i32 0, i32 0, !dbg !775
  %112 = load i32, i32* %111, align 4, !dbg !775
  %113 = call %struct.smack_value* (i32, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i32, ...)*)(i32 %112), !dbg !776
  call void @public_in(%struct.smack_value* %113), !dbg !777
  %114 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !778
  %115 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %114, i32 0, i32 0, !dbg !779
  %116 = load i32, i32* %115, align 4, !dbg !779
  %117 = call %struct.smack_value* (i32, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i32, ...)*)(i32 %116), !dbg !780
  call void @public_in(%struct.smack_value* %117), !dbg !781
  %118 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !782
  %119 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %118, i32 0, i32 0, !dbg !783
  %120 = load i32, i32* %119, align 4, !dbg !783
  %121 = call %struct.smack_value* (i32, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i32, ...)*)(i32 %120), !dbg !784
  call void @public_in(%struct.smack_value* %121), !dbg !785
  br label %122, !dbg !786

122:                                              ; preds = %94
  %123 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 0, !dbg !787
  %124 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %123, i32 0, i32 0, !dbg !787
  %125 = load i32, i32* %124, align 4, !dbg !787
  %126 = icmp eq i32 %125, 2, !dbg !787
  br i1 %126, label %128, label %127, !dbg !790

127:                                              ; preds = %122
  call void @__VERIFIER_assume(i32 0), !dbg !787
  br label %128, !dbg !787

128:                                              ; preds = %127, %122
  br label %129, !dbg !790

129:                                              ; preds = %128
  br label %130, !dbg !791

130:                                              ; preds = %129
  %131 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 1, !dbg !792
  %132 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %131, i32 0, i32 0, !dbg !792
  %133 = load i32, i32* %132, align 4, !dbg !792
  %134 = icmp eq i32 %133, 2, !dbg !792
  br i1 %134, label %136, label %135, !dbg !795

135:                                              ; preds = %130
  call void @__VERIFIER_assume(i32 0), !dbg !792
  br label %136, !dbg !792

136:                                              ; preds = %135, %130
  br label %137, !dbg !795

137:                                              ; preds = %136
  br label %138, !dbg !796

138:                                              ; preds = %137
  %139 = getelementptr inbounds %struct.gcry_mpi_point, %struct.gcry_mpi_point* %0, i32 0, i32 2, !dbg !797
  %140 = getelementptr inbounds %struct.gcry_mpi, %struct.gcry_mpi* %139, i32 0, i32 0, !dbg !797
  %141 = load i32, i32* %140, align 4, !dbg !797
  %142 = icmp eq i32 %141, 2, !dbg !797
  br i1 %142, label %144, label %143, !dbg !800

143:                                              ; preds = %138
  call void @__VERIFIER_assume(i32 0), !dbg !797
  br label %144, !dbg !797

144:                                              ; preds = %143, %138
  br label %145, !dbg !800

145:                                              ; preds = %144
  call void @ec_mul_point_182(%struct.gcry_mpi_point* %0, %struct.gcry_mpi* %1, %struct.gcry_mpi_point* %2), !dbg !801
  ret void, !dbg !802
}

declare dso_local void @__VERIFIER_assume(i32) #2

declare dso_local %struct.smack_value* @__SMACK_value(...) #2

declare dso_local void @public_in(%struct.smack_value*) #2

declare dso_local %struct.smack_value* @__SMACK_values(i8*, i32) #2

; Function Attrs: noinline nounwind uwtable
define dso_local void @mul_wrapper_t() #0 !dbg !803 {
  %1 = alloca %struct.gcry_mpi, align 4
  %2 = alloca %struct.gcry_mpi_point, align 4
  %3 = alloca %struct.gcry_mpi_point, align 4
  call void @llvm.dbg.declare(metadata %struct.gcry_mpi* %1, metadata !806, metadata !DIExpression()), !dbg !807
  call void (%struct.gcry_mpi*, ...) @getscalar(%struct.gcry_mpi* sret(%struct.gcry_mpi) align 4 %1), !dbg !808
  call void @llvm.dbg.declare(metadata %struct.gcry_mpi_point* %2, metadata !809, metadata !DIExpression()), !dbg !810
  call void (%struct.gcry_mpi_point*, ...) @getpoint(%struct.gcry_mpi_point* sret(%struct.gcry_mpi_point) align 4 %2), !dbg !811
  call void @llvm.dbg.declare(metadata %struct.gcry_mpi_point* %3, metadata !812, metadata !DIExpression()), !dbg !813
  call void (%struct.gcry_mpi_point*, ...) @getresult(%struct.gcry_mpi_point* sret(%struct.gcry_mpi_point) align 4 %3), !dbg !814
  call void @ec_mul_point_182(%struct.gcry_mpi_point* %3, %struct.gcry_mpi* %1, %struct.gcry_mpi_point* %2), !dbg !815
  ret void, !dbg !816
}

declare dso_local void @getscalar(%struct.gcry_mpi* sret(%struct.gcry_mpi) align 4, ...) #2

declare dso_local void @getpoint(%struct.gcry_mpi_point* sret(%struct.gcry_mpi_point) align 4, ...) #2

declare dso_local void @getresult(%struct.gcry_mpi_point* sret(%struct.gcry_mpi_point) align 4, ...) #2

; Function Attrs: nofree nosync nounwind readnone speculatable willreturn
declare void @llvm.dbg.value(metadata, metadata, metadata) #1

attributes #0 = { noinline nounwind uwtable "disable-tail-calls"="false" "frame-pointer"="all" "less-precise-fpmad"="false" "min-legal-vector-width"="0" "no-infs-fp-math"="false" "no-jump-tables"="false" "no-nans-fp-math"="false" "no-signed-zeros-fp-math"="false" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" "unsafe-fp-math"="false" "use-soft-float"="false" }
attributes #1 = { nofree nosync nounwind readnone speculatable willreturn }
attributes #2 = { "disable-tail-calls"="false" "frame-pointer"="all" "less-precise-fpmad"="false" "no-infs-fp-math"="false" "no-nans-fp-math"="false" "no-signed-zeros-fp-math"="false" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" "unsafe-fp-math"="false" "use-soft-float"="false" }

!llvm.dbg.cu = !{!0, !3, !13}
!llvm.ident = !{!18, !18, !18}
!llvm.module.flags = !{!19, !20, !21}

!0 = distinct !DICompileUnit(language: DW_LANG_C99, file: !1, producer: "clang version 12.0.1 (https://github.com/conda-forge/clangdev-feedstock d44358f44aef33e9fa7c5f93e2481ee8f1a04ab6)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, enums: !2, splitDebugInlining: false, nameTableKind: None)
!1 = !DIFile(filename: "../src/gcry_ec.c", directory: "/home/ac7240/Documents/assignments/CT_Prover/bech/libgcrypt/EC_182")
!2 = !{}
!3 = distinct !DICompileUnit(language: DW_LANG_C99, file: !4, producer: "clang version 12.0.1 (https://github.com/conda-forge/clangdev-feedstock d44358f44aef33e9fa7c5f93e2481ee8f1a04ab6)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, enums: !2, retainedTypes: !5, splitDebugInlining: false, nameTableKind: None)
!4 = !DIFile(filename: "../src/gcry_mpi.c", directory: "/home/ac7240/Documents/assignments/CT_Prover/bech/libgcrypt/EC_182")
!5 = !{!6}
!6 = !DIDerivedType(tag: DW_TAG_typedef, name: "mpi_limb_t", file: !7, line: 9, baseType: !8)
!7 = !DIFile(filename: "../src/gcry_toy.h", directory: "/home/ac7240/Documents/assignments/CT_Prover/bech/libgcrypt/EC_182")
!8 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint32_t", file: !9, line: 26, baseType: !10)
!9 = !DIFile(filename: "miniforge3/envs/ctprover/x86_64-conda-linux-gnu/sysroot/usr/include/bits/stdint-uintn.h", directory: "/home/ac7240")
!10 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint32_t", file: !11, line: 42, baseType: !12)
!11 = !DIFile(filename: "miniforge3/envs/ctprover/x86_64-conda-linux-gnu/sysroot/usr/include/bits/types.h", directory: "/home/ac7240")
!12 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!13 = distinct !DICompileUnit(language: DW_LANG_C99, file: !14, producer: "clang version 12.0.1 (https://github.com/conda-forge/clangdev-feedstock d44358f44aef33e9fa7c5f93e2481ee8f1a04ab6)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, enums: !2, retainedTypes: !15, splitDebugInlining: false, nameTableKind: None)
!14 = !DIFile(filename: "mul.c", directory: "/home/ac7240/Documents/assignments/CT_Prover/bech/libgcrypt/EC_182")
!15 = !{!16}
!16 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !17, size: 64)
!17 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!18 = !{!"clang version 12.0.1 (https://github.com/conda-forge/clangdev-feedstock d44358f44aef33e9fa7c5f93e2481ee8f1a04ab6)"}
!19 = !{i32 7, !"Dwarf Version", i32 4}
!20 = !{i32 2, !"Debug Info Version", i32 3}
!21 = !{i32 1, !"wchar_size", i32 4}
!22 = distinct !DISubprogram(name: "ec_mul_point_163", scope: !1, file: !1, line: 92, type: !23, scopeLine: 93, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !0, retainedNodes: !2)
!23 = !DISubroutineType(types: !24)
!24 = !{null, !25, !44, !25}
!25 = !DIDerivedType(tag: DW_TAG_typedef, name: "mpi_point_t", file: !7, line: 36, baseType: !26)
!26 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !27, size: 64)
!27 = !DIDerivedType(tag: DW_TAG_typedef, name: "mpi_point_struct", file: !7, line: 35, baseType: !28)
!28 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "gcry_mpi_point", file: !7, line: 29, size: 576, elements: !29)
!29 = !{!30, !42, !43}
!30 = !DIDerivedType(tag: DW_TAG_member, name: "x", scope: !28, file: !7, line: 31, baseType: !31, size: 192)
!31 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "gcry_mpi", file: !7, line: 19, size: 192, elements: !32)
!32 = !{!33, !35, !36, !37, !38}
!33 = !DIDerivedType(tag: DW_TAG_member, name: "alloced", scope: !31, file: !7, line: 21, baseType: !34, size: 32)
!34 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!35 = !DIDerivedType(tag: DW_TAG_member, name: "nlimbs", scope: !31, file: !7, line: 22, baseType: !34, size: 32, offset: 32)
!36 = !DIDerivedType(tag: DW_TAG_member, name: "sign", scope: !31, file: !7, line: 23, baseType: !34, size: 32, offset: 64)
!37 = !DIDerivedType(tag: DW_TAG_member, name: "flags", scope: !31, file: !7, line: 24, baseType: !12, size: 32, offset: 96)
!38 = !DIDerivedType(tag: DW_TAG_member, name: "d", scope: !31, file: !7, line: 25, baseType: !39, size: 64, offset: 128)
!39 = !DICompositeType(tag: DW_TAG_array_type, baseType: !6, size: 64, elements: !40)
!40 = !{!41}
!41 = !DISubrange(count: 2)
!42 = !DIDerivedType(tag: DW_TAG_member, name: "y", scope: !28, file: !7, line: 32, baseType: !31, size: 192, offset: 192)
!43 = !DIDerivedType(tag: DW_TAG_member, name: "z", scope: !28, file: !7, line: 33, baseType: !31, size: 192, offset: 384)
!44 = !DIDerivedType(tag: DW_TAG_typedef, name: "gcry_mpi_t", file: !7, line: 27, baseType: !45)
!45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !31, size: 64)
!46 = !DILocalVariable(name: "result", arg: 1, scope: !22, file: !1, line: 92, type: !25)
!47 = !DILocation(line: 0, scope: !22)
!48 = !DILocalVariable(name: "scalar", arg: 2, scope: !22, file: !1, line: 92, type: !44)
!49 = !DILocalVariable(name: "point", arg: 3, scope: !22, file: !1, line: 92, type: !25)
!50 = !DILocation(line: 97, column: 11, scope: !22)
!51 = !DILocalVariable(name: "nbits", scope: !22, file: !1, line: 94, type: !12)
!52 = !DILocation(line: 98, column: 3, scope: !22)
!53 = !DILocation(line: 99, column: 3, scope: !22)
!54 = !DILocation(line: 100, column: 3, scope: !22)
!55 = !DILocation(line: 102, column: 7, scope: !56)
!56 = distinct !DILexicalBlock(scope: !22, file: !1, line: 102, column: 7)
!57 = !DILocation(line: 102, column: 7, scope: !22)
!58 = !DILocalVariable(name: "tmppnt", scope: !59, file: !1, line: 106, type: !27)
!59 = distinct !DILexicalBlock(scope: !56, file: !1, line: 103, column: 5)
!60 = !DILocation(line: 106, column: 24, scope: !59)
!61 = !DILocation(line: 108, column: 7, scope: !59)
!62 = !DILocation(line: 109, column: 19, scope: !63)
!63 = distinct !DILexicalBlock(scope: !59, file: !1, line: 109, column: 7)
!64 = !DILocalVariable(name: "j", scope: !22, file: !1, line: 95, type: !34)
!65 = !DILocation(line: 109, column: 12, scope: !63)
!66 = !DILocation(line: 0, scope: !63)
!67 = !DILocation(line: 109, column: 25, scope: !68)
!68 = distinct !DILexicalBlock(scope: !63, file: !1, line: 109, column: 7)
!69 = !DILocation(line: 109, column: 7, scope: !63)
!70 = !DILocation(line: 111, column: 11, scope: !71)
!71 = distinct !DILexicalBlock(scope: !68, file: !1, line: 110, column: 9)
!72 = !DILocation(line: 112, column: 11, scope: !71)
!73 = !DILocation(line: 113, column: 15, scope: !74)
!74 = distinct !DILexicalBlock(scope: !71, file: !1, line: 113, column: 15)
!75 = !DILocation(line: 113, column: 15, scope: !71)
!76 = !DILocation(line: 114, column: 13, scope: !74)
!77 = !DILocation(line: 115, column: 9, scope: !71)
!78 = !DILocation(line: 109, column: 32, scope: !68)
!79 = !DILocation(line: 109, column: 7, scope: !68)
!80 = distinct !{!80, !69, !81, !82}
!81 = !DILocation(line: 115, column: 9, scope: !63)
!82 = !{!"llvm.loop.mustprogress"}
!83 = !DILocation(line: 116, column: 5, scope: !59)
!84 = !DILocation(line: 119, column: 19, scope: !85)
!85 = distinct !DILexicalBlock(scope: !86, file: !1, line: 119, column: 7)
!86 = distinct !DILexicalBlock(scope: !56, file: !1, line: 118, column: 5)
!87 = !DILocation(line: 119, column: 12, scope: !85)
!88 = !DILocation(line: 0, scope: !85)
!89 = !DILocation(line: 119, column: 25, scope: !90)
!90 = distinct !DILexicalBlock(scope: !85, file: !1, line: 119, column: 7)
!91 = !DILocation(line: 119, column: 7, scope: !85)
!92 = !DILocation(line: 121, column: 11, scope: !93)
!93 = distinct !DILexicalBlock(scope: !90, file: !1, line: 120, column: 9)
!94 = !DILocation(line: 122, column: 15, scope: !95)
!95 = distinct !DILexicalBlock(scope: !93, file: !1, line: 122, column: 15)
!96 = !DILocation(line: 122, column: 15, scope: !93)
!97 = !DILocation(line: 123, column: 13, scope: !95)
!98 = !DILocation(line: 124, column: 9, scope: !93)
!99 = !DILocation(line: 119, column: 32, scope: !90)
!100 = !DILocation(line: 119, column: 7, scope: !90)
!101 = distinct !{!101, !91, !102, !82}
!102 = !DILocation(line: 124, column: 9, scope: !85)
!103 = !DILocation(line: 126, column: 1, scope: !22)
!104 = distinct !DISubprogram(name: "point_init", scope: !1, file: !1, line: 20, type: !105, scopeLine: 21, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !0, retainedNodes: !2)
!105 = !DISubroutineType(types: !106)
!106 = !{null, !25}
!107 = !DILocalVariable(name: "p", arg: 1, scope: !104, file: !1, line: 20, type: !25)
!108 = !DILocation(line: 0, scope: !104)
!109 = !DILocation(line: 22, column: 16, scope: !104)
!110 = !DILocation(line: 22, column: 3, scope: !104)
!111 = !DILocation(line: 23, column: 16, scope: !104)
!112 = !DILocation(line: 23, column: 3, scope: !104)
!113 = !DILocation(line: 24, column: 16, scope: !104)
!114 = !DILocation(line: 24, column: 3, scope: !104)
!115 = !DILocation(line: 25, column: 1, scope: !104)
!116 = distinct !DISubprogram(name: "ec_dup_point", scope: !1, file: !1, line: 29, type: !117, scopeLine: 30, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !0, retainedNodes: !2)
!117 = !DISubroutineType(types: !118)
!118 = !{null, !25, !25}
!119 = !DILocalVariable(name: "result", arg: 1, scope: !116, file: !1, line: 29, type: !25)
!120 = !DILocation(line: 0, scope: !116)
!121 = !DILocalVariable(name: "point", arg: 2, scope: !116, file: !1, line: 29, type: !25)
!122 = !DILocalVariable(name: "i", scope: !116, file: !1, line: 31, type: !34)
!123 = !DILocation(line: 34, column: 8, scope: !124)
!124 = distinct !DILexicalBlock(scope: !116, file: !1, line: 34, column: 3)
!125 = !DILocation(line: 0, scope: !124)
!126 = !DILocation(line: 34, column: 17, scope: !127)
!127 = distinct !DILexicalBlock(scope: !124, file: !1, line: 34, column: 3)
!128 = !DILocation(line: 34, column: 3, scope: !124)
!129 = !DILocation(line: 36, column: 18, scope: !130)
!130 = distinct !DILexicalBlock(scope: !127, file: !1, line: 35, column: 5)
!131 = !DILocation(line: 36, column: 20, scope: !130)
!132 = !DILocation(line: 36, column: 11, scope: !130)
!133 = !DILocalVariable(name: "x", scope: !116, file: !1, line: 32, type: !6)
!134 = !DILocation(line: 37, column: 18, scope: !130)
!135 = !DILocation(line: 37, column: 20, scope: !130)
!136 = !DILocation(line: 37, column: 11, scope: !130)
!137 = !DILocalVariable(name: "y", scope: !116, file: !1, line: 32, type: !6)
!138 = !DILocation(line: 38, column: 18, scope: !130)
!139 = !DILocation(line: 38, column: 20, scope: !130)
!140 = !DILocation(line: 38, column: 11, scope: !130)
!141 = !DILocalVariable(name: "z", scope: !116, file: !1, line: 32, type: !6)
!142 = !DILocation(line: 39, column: 26, scope: !130)
!143 = !DILocation(line: 39, column: 30, scope: !130)
!144 = !DILocation(line: 39, column: 15, scope: !130)
!145 = !DILocation(line: 39, column: 17, scope: !130)
!146 = !DILocation(line: 39, column: 7, scope: !130)
!147 = !DILocation(line: 39, column: 22, scope: !130)
!148 = !DILocation(line: 40, column: 26, scope: !130)
!149 = !DILocation(line: 40, column: 34, scope: !130)
!150 = !DILocation(line: 40, column: 30, scope: !130)
!151 = !DILocation(line: 40, column: 15, scope: !130)
!152 = !DILocation(line: 40, column: 17, scope: !130)
!153 = !DILocation(line: 40, column: 7, scope: !130)
!154 = !DILocation(line: 40, column: 22, scope: !130)
!155 = !DILocation(line: 41, column: 26, scope: !130)
!156 = !DILocation(line: 41, column: 34, scope: !130)
!157 = !DILocation(line: 41, column: 30, scope: !130)
!158 = !DILocation(line: 41, column: 15, scope: !130)
!159 = !DILocation(line: 41, column: 17, scope: !130)
!160 = !DILocation(line: 41, column: 7, scope: !130)
!161 = !DILocation(line: 41, column: 22, scope: !130)
!162 = !DILocation(line: 42, column: 5, scope: !130)
!163 = !DILocation(line: 34, column: 30, scope: !127)
!164 = !DILocation(line: 34, column: 3, scope: !127)
!165 = distinct !{!165, !128, !166, !82}
!166 = !DILocation(line: 42, column: 5, scope: !124)
!167 = !DILocation(line: 43, column: 11, scope: !116)
!168 = !DILocation(line: 43, column: 13, scope: !116)
!169 = !DILocation(line: 43, column: 20, scope: !116)
!170 = !DILocation(line: 44, column: 11, scope: !116)
!171 = !DILocation(line: 44, column: 13, scope: !116)
!172 = !DILocation(line: 44, column: 20, scope: !116)
!173 = !DILocation(line: 45, column: 11, scope: !116)
!174 = !DILocation(line: 45, column: 13, scope: !116)
!175 = !DILocation(line: 45, column: 20, scope: !116)
!176 = !DILocation(line: 46, column: 1, scope: !116)
!177 = distinct !DISubprogram(name: "ec_add_points", scope: !1, file: !1, line: 50, type: !178, scopeLine: 51, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !0, retainedNodes: !2)
!178 = !DISubroutineType(types: !179)
!179 = !{null, !25, !25, !25}
!180 = !DILocalVariable(name: "result", arg: 1, scope: !177, file: !1, line: 50, type: !25)
!181 = !DILocation(line: 0, scope: !177)
!182 = !DILocalVariable(name: "p1", arg: 2, scope: !177, file: !1, line: 50, type: !25)
!183 = !DILocalVariable(name: "p2", arg: 3, scope: !177, file: !1, line: 50, type: !25)
!184 = !DILocalVariable(name: "i", scope: !177, file: !1, line: 52, type: !34)
!185 = !DILocation(line: 54, column: 8, scope: !186)
!186 = distinct !DILexicalBlock(scope: !177, file: !1, line: 54, column: 3)
!187 = !DILocation(line: 0, scope: !186)
!188 = !DILocation(line: 54, column: 17, scope: !189)
!189 = distinct !DILexicalBlock(scope: !186, file: !1, line: 54, column: 3)
!190 = !DILocation(line: 54, column: 3, scope: !186)
!191 = !DILocation(line: 56, column: 28, scope: !192)
!192 = distinct !DILexicalBlock(scope: !189, file: !1, line: 55, column: 5)
!193 = !DILocation(line: 56, column: 30, scope: !192)
!194 = !DILocation(line: 56, column: 24, scope: !192)
!195 = !DILocation(line: 56, column: 41, scope: !192)
!196 = !DILocation(line: 56, column: 43, scope: !192)
!197 = !DILocation(line: 56, column: 37, scope: !192)
!198 = !DILocation(line: 56, column: 35, scope: !192)
!199 = !DILocation(line: 56, column: 54, scope: !192)
!200 = !DILocation(line: 56, column: 56, scope: !192)
!201 = !DILocation(line: 56, column: 50, scope: !192)
!202 = !DILocation(line: 56, column: 67, scope: !192)
!203 = !DILocation(line: 56, column: 69, scope: !192)
!204 = !DILocation(line: 56, column: 63, scope: !192)
!205 = !DILocation(line: 56, column: 61, scope: !192)
!206 = !DILocation(line: 56, column: 48, scope: !192)
!207 = !DILocation(line: 56, column: 15, scope: !192)
!208 = !DILocation(line: 56, column: 17, scope: !192)
!209 = !DILocation(line: 56, column: 7, scope: !192)
!210 = !DILocation(line: 56, column: 22, scope: !192)
!211 = !DILocation(line: 57, column: 28, scope: !192)
!212 = !DILocation(line: 57, column: 30, scope: !192)
!213 = !DILocation(line: 57, column: 24, scope: !192)
!214 = !DILocation(line: 57, column: 41, scope: !192)
!215 = !DILocation(line: 57, column: 43, scope: !192)
!216 = !DILocation(line: 57, column: 37, scope: !192)
!217 = !DILocation(line: 57, column: 35, scope: !192)
!218 = !DILocation(line: 57, column: 54, scope: !192)
!219 = !DILocation(line: 57, column: 56, scope: !192)
!220 = !DILocation(line: 57, column: 50, scope: !192)
!221 = !DILocation(line: 57, column: 67, scope: !192)
!222 = !DILocation(line: 57, column: 69, scope: !192)
!223 = !DILocation(line: 57, column: 63, scope: !192)
!224 = !DILocation(line: 57, column: 61, scope: !192)
!225 = !DILocation(line: 57, column: 48, scope: !192)
!226 = !DILocation(line: 57, column: 15, scope: !192)
!227 = !DILocation(line: 57, column: 17, scope: !192)
!228 = !DILocation(line: 57, column: 7, scope: !192)
!229 = !DILocation(line: 57, column: 22, scope: !192)
!230 = !DILocation(line: 58, column: 28, scope: !192)
!231 = !DILocation(line: 58, column: 30, scope: !192)
!232 = !DILocation(line: 58, column: 24, scope: !192)
!233 = !DILocation(line: 58, column: 41, scope: !192)
!234 = !DILocation(line: 58, column: 43, scope: !192)
!235 = !DILocation(line: 58, column: 37, scope: !192)
!236 = !DILocation(line: 58, column: 35, scope: !192)
!237 = !DILocation(line: 58, column: 15, scope: !192)
!238 = !DILocation(line: 58, column: 17, scope: !192)
!239 = !DILocation(line: 58, column: 7, scope: !192)
!240 = !DILocation(line: 58, column: 22, scope: !192)
!241 = !DILocation(line: 59, column: 5, scope: !192)
!242 = !DILocation(line: 54, column: 30, scope: !189)
!243 = !DILocation(line: 54, column: 3, scope: !189)
!244 = distinct !{!244, !190, !245, !82}
!245 = !DILocation(line: 59, column: 5, scope: !186)
!246 = !DILocation(line: 60, column: 11, scope: !177)
!247 = !DILocation(line: 60, column: 13, scope: !177)
!248 = !DILocation(line: 60, column: 20, scope: !177)
!249 = !DILocation(line: 61, column: 11, scope: !177)
!250 = !DILocation(line: 61, column: 13, scope: !177)
!251 = !DILocation(line: 61, column: 20, scope: !177)
!252 = !DILocation(line: 62, column: 11, scope: !177)
!253 = !DILocation(line: 62, column: 13, scope: !177)
!254 = !DILocation(line: 62, column: 20, scope: !177)
!255 = !DILocation(line: 63, column: 1, scope: !177)
!256 = distinct !DISubprogram(name: "point_set", scope: !1, file: !1, line: 66, type: !117, scopeLine: 67, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !0, retainedNodes: !2)
!257 = !DILocalVariable(name: "d", arg: 1, scope: !256, file: !1, line: 66, type: !25)
!258 = !DILocation(line: 0, scope: !256)
!259 = !DILocalVariable(name: "s", arg: 2, scope: !256, file: !1, line: 66, type: !25)
!260 = !DILocalVariable(name: "i", scope: !256, file: !1, line: 68, type: !34)
!261 = !DILocation(line: 70, column: 8, scope: !262)
!262 = distinct !DILexicalBlock(scope: !256, file: !1, line: 70, column: 3)
!263 = !DILocation(line: 0, scope: !262)
!264 = !DILocation(line: 70, column: 17, scope: !265)
!265 = distinct !DILexicalBlock(scope: !262, file: !1, line: 70, column: 3)
!266 = !DILocation(line: 70, column: 3, scope: !262)
!267 = !DILocation(line: 72, column: 22, scope: !268)
!268 = distinct !DILexicalBlock(scope: !265, file: !1, line: 71, column: 5)
!269 = !DILocation(line: 72, column: 24, scope: !268)
!270 = !DILocation(line: 72, column: 19, scope: !268)
!271 = !DILocation(line: 72, column: 10, scope: !268)
!272 = !DILocation(line: 72, column: 12, scope: !268)
!273 = !DILocation(line: 72, column: 7, scope: !268)
!274 = !DILocation(line: 72, column: 17, scope: !268)
!275 = !DILocation(line: 73, column: 22, scope: !268)
!276 = !DILocation(line: 73, column: 24, scope: !268)
!277 = !DILocation(line: 73, column: 19, scope: !268)
!278 = !DILocation(line: 73, column: 10, scope: !268)
!279 = !DILocation(line: 73, column: 12, scope: !268)
!280 = !DILocation(line: 73, column: 7, scope: !268)
!281 = !DILocation(line: 73, column: 17, scope: !268)
!282 = !DILocation(line: 74, column: 22, scope: !268)
!283 = !DILocation(line: 74, column: 24, scope: !268)
!284 = !DILocation(line: 74, column: 19, scope: !268)
!285 = !DILocation(line: 74, column: 10, scope: !268)
!286 = !DILocation(line: 74, column: 12, scope: !268)
!287 = !DILocation(line: 74, column: 7, scope: !268)
!288 = !DILocation(line: 74, column: 17, scope: !268)
!289 = !DILocation(line: 75, column: 5, scope: !268)
!290 = !DILocation(line: 70, column: 30, scope: !265)
!291 = !DILocation(line: 70, column: 3, scope: !265)
!292 = distinct !{!292, !266, !293, !82}
!293 = !DILocation(line: 75, column: 5, scope: !262)
!294 = !DILocation(line: 76, column: 20, scope: !256)
!295 = !DILocation(line: 76, column: 22, scope: !256)
!296 = !DILocation(line: 76, column: 6, scope: !256)
!297 = !DILocation(line: 76, column: 8, scope: !256)
!298 = !DILocation(line: 76, column: 15, scope: !256)
!299 = !DILocation(line: 77, column: 20, scope: !256)
!300 = !DILocation(line: 77, column: 22, scope: !256)
!301 = !DILocation(line: 77, column: 6, scope: !256)
!302 = !DILocation(line: 77, column: 8, scope: !256)
!303 = !DILocation(line: 77, column: 15, scope: !256)
!304 = !DILocation(line: 78, column: 20, scope: !256)
!305 = !DILocation(line: 78, column: 22, scope: !256)
!306 = !DILocation(line: 78, column: 6, scope: !256)
!307 = !DILocation(line: 78, column: 8, scope: !256)
!308 = !DILocation(line: 78, column: 15, scope: !256)
!309 = !DILocation(line: 79, column: 1, scope: !256)
!310 = distinct !DISubprogram(name: "fe_init", scope: !1, file: !1, line: 11, type: !311, scopeLine: 12, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !0, retainedNodes: !2)
!311 = !DISubroutineType(types: !312)
!312 = !{null, !44}
!313 = !DILocalVariable(name: "a", arg: 1, scope: !310, file: !1, line: 11, type: !44)
!314 = !DILocation(line: 0, scope: !310)
!315 = !DILocation(line: 13, column: 6, scope: !310)
!316 = !DILocation(line: 13, column: 14, scope: !310)
!317 = !DILocation(line: 14, column: 6, scope: !310)
!318 = !DILocation(line: 14, column: 13, scope: !310)
!319 = !DILocation(line: 15, column: 6, scope: !310)
!320 = !DILocation(line: 15, column: 11, scope: !310)
!321 = !DILocation(line: 16, column: 6, scope: !310)
!322 = !DILocation(line: 16, column: 12, scope: !310)
!323 = !DILocation(line: 17, column: 1, scope: !310)
!324 = distinct !DISubprogram(name: "ec_mul_point_182", scope: !1, file: !1, line: 130, type: !23, scopeLine: 131, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !0, retainedNodes: !2)
!325 = !DILocalVariable(name: "result", arg: 1, scope: !324, file: !1, line: 130, type: !25)
!326 = !DILocation(line: 0, scope: !324)
!327 = !DILocalVariable(name: "scalar", arg: 2, scope: !324, file: !1, line: 130, type: !44)
!328 = !DILocalVariable(name: "point", arg: 3, scope: !324, file: !1, line: 130, type: !25)
!329 = !DILocation(line: 135, column: 11, scope: !324)
!330 = !DILocalVariable(name: "nbits", scope: !324, file: !1, line: 132, type: !12)
!331 = !DILocation(line: 136, column: 3, scope: !324)
!332 = !DILocation(line: 137, column: 3, scope: !324)
!333 = !DILocation(line: 138, column: 3, scope: !324)
!334 = !DILocation(line: 140, column: 7, scope: !335)
!335 = distinct !DILexicalBlock(scope: !324, file: !1, line: 140, column: 7)
!336 = !DILocation(line: 140, column: 7, scope: !324)
!337 = !DILocalVariable(name: "tmppnt", scope: !338, file: !1, line: 144, type: !27)
!338 = distinct !DILexicalBlock(scope: !335, file: !1, line: 141, column: 5)
!339 = !DILocation(line: 144, column: 24, scope: !338)
!340 = !DILocation(line: 146, column: 7, scope: !338)
!341 = !DILocation(line: 147, column: 19, scope: !342)
!342 = distinct !DILexicalBlock(scope: !338, file: !1, line: 147, column: 7)
!343 = !DILocalVariable(name: "j", scope: !324, file: !1, line: 133, type: !34)
!344 = !DILocation(line: 147, column: 12, scope: !342)
!345 = !DILocation(line: 0, scope: !342)
!346 = !DILocation(line: 147, column: 25, scope: !347)
!347 = distinct !DILexicalBlock(scope: !342, file: !1, line: 147, column: 7)
!348 = !DILocation(line: 147, column: 7, scope: !342)
!349 = !DILocation(line: 149, column: 11, scope: !350)
!350 = distinct !DILexicalBlock(scope: !347, file: !1, line: 148, column: 9)
!351 = !DILocation(line: 150, column: 11, scope: !350)
!352 = !DILocation(line: 151, column: 45, scope: !350)
!353 = !DILocation(line: 151, column: 11, scope: !350)
!354 = !DILocation(line: 152, column: 9, scope: !350)
!355 = !DILocation(line: 147, column: 32, scope: !347)
!356 = !DILocation(line: 147, column: 7, scope: !347)
!357 = distinct !{!357, !348, !358, !82}
!358 = !DILocation(line: 152, column: 9, scope: !342)
!359 = !DILocation(line: 153, column: 5, scope: !338)
!360 = !DILocation(line: 156, column: 19, scope: !361)
!361 = distinct !DILexicalBlock(scope: !362, file: !1, line: 156, column: 7)
!362 = distinct !DILexicalBlock(scope: !335, file: !1, line: 155, column: 5)
!363 = !DILocation(line: 156, column: 12, scope: !361)
!364 = !DILocation(line: 0, scope: !361)
!365 = !DILocation(line: 156, column: 25, scope: !366)
!366 = distinct !DILexicalBlock(scope: !361, file: !1, line: 156, column: 7)
!367 = !DILocation(line: 156, column: 7, scope: !361)
!368 = !DILocation(line: 158, column: 11, scope: !369)
!369 = distinct !DILexicalBlock(scope: !366, file: !1, line: 157, column: 9)
!370 = !DILocation(line: 159, column: 15, scope: !371)
!371 = distinct !DILexicalBlock(scope: !369, file: !1, line: 159, column: 15)
!372 = !DILocation(line: 159, column: 15, scope: !369)
!373 = !DILocation(line: 160, column: 13, scope: !371)
!374 = !DILocation(line: 161, column: 9, scope: !369)
!375 = !DILocation(line: 156, column: 32, scope: !366)
!376 = !DILocation(line: 156, column: 7, scope: !366)
!377 = distinct !{!377, !367, !378, !82}
!378 = !DILocation(line: 161, column: 9, scope: !361)
!379 = !DILocation(line: 163, column: 1, scope: !324)
!380 = distinct !DISubprogram(name: "point_swap_cond", scope: !1, file: !1, line: 83, type: !381, scopeLine: 84, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !0, retainedNodes: !2)
!381 = !DISubroutineType(types: !382)
!382 = !{null, !25, !25, !383}
!383 = !DIBasicType(name: "long unsigned int", size: 64, encoding: DW_ATE_unsigned)
!384 = !DILocalVariable(name: "d", arg: 1, scope: !380, file: !1, line: 83, type: !25)
!385 = !DILocation(line: 0, scope: !380)
!386 = !DILocalVariable(name: "s", arg: 2, scope: !380, file: !1, line: 83, type: !25)
!387 = !DILocalVariable(name: "swap", arg: 3, scope: !380, file: !1, line: 83, type: !383)
!388 = !DILocation(line: 85, column: 3, scope: !380)
!389 = !DILocation(line: 86, column: 3, scope: !380)
!390 = !DILocation(line: 87, column: 3, scope: !380)
!391 = !DILocation(line: 88, column: 1, scope: !380)
!392 = distinct !DISubprogram(name: "_gcry_mpi_normalize", scope: !4, file: !4, line: 38, type: !393, scopeLine: 39, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !3, retainedNodes: !2)
!393 = !DISubroutineType(types: !394)
!394 = !{null, !395}
!395 = !DIDerivedType(tag: DW_TAG_typedef, name: "gcry_mpi_t", file: !7, line: 27, baseType: !396)
!396 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !397, size: 64)
!397 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "gcry_mpi", file: !7, line: 19, size: 192, elements: !398)
!398 = !{!399, !400, !401, !402, !403}
!399 = !DIDerivedType(tag: DW_TAG_member, name: "alloced", scope: !397, file: !7, line: 21, baseType: !34, size: 32)
!400 = !DIDerivedType(tag: DW_TAG_member, name: "nlimbs", scope: !397, file: !7, line: 22, baseType: !34, size: 32, offset: 32)
!401 = !DIDerivedType(tag: DW_TAG_member, name: "sign", scope: !397, file: !7, line: 23, baseType: !34, size: 32, offset: 64)
!402 = !DIDerivedType(tag: DW_TAG_member, name: "flags", scope: !397, file: !7, line: 24, baseType: !12, size: 32, offset: 96)
!403 = !DIDerivedType(tag: DW_TAG_member, name: "d", scope: !397, file: !7, line: 25, baseType: !39, size: 64, offset: 128)
!404 = !DILocalVariable(name: "a", arg: 1, scope: !392, file: !4, line: 38, type: !395)
!405 = !DILocation(line: 0, scope: !392)
!406 = !DILocation(line: 40, column: 9, scope: !407)
!407 = distinct !DILexicalBlock(scope: !392, file: !4, line: 40, column: 9)
!408 = !DILocation(line: 40, column: 9, scope: !392)
!409 = !DILocation(line: 41, column: 2, scope: !407)
!410 = !DILocation(line: 43, column: 5, scope: !392)
!411 = !DILocation(line: 43, column: 15, scope: !412)
!412 = distinct !DILexicalBlock(scope: !413, file: !4, line: 43, column: 5)
!413 = distinct !DILexicalBlock(scope: !392, file: !4, line: 43, column: 5)
!414 = !DILocation(line: 43, column: 12, scope: !412)
!415 = !DILocation(line: 43, column: 22, scope: !412)
!416 = !DILocation(line: 43, column: 29, scope: !412)
!417 = !DILocation(line: 43, column: 34, scope: !412)
!418 = !DILocation(line: 43, column: 40, scope: !412)
!419 = !DILocation(line: 43, column: 26, scope: !412)
!420 = !DILocation(line: 43, column: 25, scope: !412)
!421 = !DILocation(line: 0, scope: !412)
!422 = !DILocation(line: 43, column: 5, scope: !413)
!423 = !DILocation(line: 43, column: 48, scope: !412)
!424 = !DILocation(line: 43, column: 54, scope: !412)
!425 = !DILocation(line: 43, column: 5, scope: !412)
!426 = distinct !{!426, !422, !427, !82}
!427 = !DILocation(line: 44, column: 2, scope: !413)
!428 = !DILocation(line: 45, column: 1, scope: !392)
!429 = distinct !DISubprogram(name: "_gcry_mpi_get_nbits", scope: !4, file: !4, line: 49, type: !430, scopeLine: 50, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !3, retainedNodes: !2)
!430 = !DISubroutineType(types: !431)
!431 = !{!12, !395}
!432 = !DILocalVariable(name: "a", arg: 1, scope: !429, file: !4, line: 49, type: !395)
!433 = !DILocation(line: 0, scope: !429)
!434 = !DILocation(line: 53, column: 9, scope: !435)
!435 = distinct !DILexicalBlock(scope: !429, file: !4, line: 53, column: 9)
!436 = !DILocation(line: 53, column: 9, scope: !429)
!437 = !DILocation(line: 54, column: 12, scope: !438)
!438 = distinct !DILexicalBlock(scope: !435, file: !4, line: 53, column: 28)
!439 = !DILocation(line: 54, column: 2, scope: !438)
!440 = !DILocation(line: 57, column: 5, scope: !429)
!441 = !DILocation(line: 58, column: 12, scope: !442)
!442 = distinct !DILexicalBlock(scope: !429, file: !4, line: 58, column: 9)
!443 = !DILocation(line: 58, column: 9, scope: !442)
!444 = !DILocation(line: 58, column: 9, scope: !429)
!445 = !DILocation(line: 59, column: 24, scope: !446)
!446 = distinct !DILexicalBlock(scope: !442, file: !4, line: 58, column: 21)
!447 = !DILocation(line: 59, column: 29, scope: !446)
!448 = !DILocation(line: 59, column: 35, scope: !446)
!449 = !DILocation(line: 59, column: 21, scope: !446)
!450 = !DILocalVariable(name: "alimb", scope: !446, file: !4, line: 59, type: !6)
!451 = !DILocation(line: 0, scope: !446)
!452 = !DILocation(line: 60, column: 6, scope: !453)
!453 = distinct !DILexicalBlock(scope: !446, file: !4, line: 60, column: 6)
!454 = !DILocation(line: 60, column: 6, scope: !446)
!455 = !DILocation(line: 61, column: 6, scope: !453)
!456 = !DILocalVariable(name: "n", scope: !429, file: !4, line: 51, type: !12)
!457 = !DILocation(line: 0, scope: !453)
!458 = !DILocation(line: 64, column: 24, scope: !446)
!459 = !DILocation(line: 64, column: 34, scope: !446)
!460 = !DILocation(line: 64, column: 40, scope: !446)
!461 = !DILocation(line: 64, column: 44, scope: !446)
!462 = !DILocation(line: 64, column: 28, scope: !446)
!463 = !DILocation(line: 65, column: 5, scope: !446)
!464 = !DILocation(line: 0, scope: !442)
!465 = !DILocation(line: 68, column: 5, scope: !429)
!466 = !DILocation(line: 69, column: 1, scope: !429)
!467 = distinct !DISubprogram(name: "toy_clz", scope: !4, file: !4, line: 11, type: !468, scopeLine: 12, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !3, retainedNodes: !2)
!468 = !DISubroutineType(types: !469)
!469 = !{!12, !6}
!470 = !DILocalVariable(name: "x", arg: 1, scope: !467, file: !4, line: 11, type: !6)
!471 = !DILocation(line: 0, scope: !467)
!472 = !DILocalVariable(name: "n", scope: !467, file: !4, line: 13, type: !12)
!473 = !DILocation(line: 15, column: 11, scope: !467)
!474 = !DILocation(line: 15, column: 5, scope: !467)
!475 = !DILocation(line: 15, column: 36, scope: !467)
!476 = !DILocation(line: 15, column: 30, scope: !467)
!477 = !DILocation(line: 16, column: 11, scope: !467)
!478 = !DILocation(line: 16, column: 5, scope: !467)
!479 = !DILocation(line: 16, column: 36, scope: !467)
!480 = !DILocation(line: 16, column: 30, scope: !467)
!481 = !DILocation(line: 17, column: 11, scope: !467)
!482 = !DILocation(line: 17, column: 5, scope: !467)
!483 = !DILocation(line: 17, column: 36, scope: !467)
!484 = !DILocation(line: 17, column: 30, scope: !467)
!485 = !DILocation(line: 18, column: 11, scope: !467)
!486 = !DILocation(line: 18, column: 5, scope: !467)
!487 = !DILocation(line: 18, column: 36, scope: !467)
!488 = !DILocation(line: 18, column: 30, scope: !467)
!489 = !DILocation(line: 19, column: 11, scope: !467)
!490 = !DILocation(line: 19, column: 5, scope: !467)
!491 = !DILocation(line: 19, column: 36, scope: !467)
!492 = !DILocation(line: 19, column: 30, scope: !467)
!493 = !DILocation(line: 20, column: 11, scope: !467)
!494 = !DILocation(line: 20, column: 5, scope: !467)
!495 = !DILocation(line: 20, column: 36, scope: !467)
!496 = !DILocation(line: 20, column: 30, scope: !467)
!497 = !DILocation(line: 21, column: 11, scope: !467)
!498 = !DILocation(line: 21, column: 5, scope: !467)
!499 = !DILocation(line: 21, column: 36, scope: !467)
!500 = !DILocation(line: 21, column: 30, scope: !467)
!501 = !DILocation(line: 22, column: 11, scope: !467)
!502 = !DILocation(line: 22, column: 5, scope: !467)
!503 = !DILocation(line: 22, column: 36, scope: !467)
!504 = !DILocation(line: 22, column: 30, scope: !467)
!505 = !DILocation(line: 23, column: 11, scope: !467)
!506 = !DILocation(line: 23, column: 5, scope: !467)
!507 = !DILocation(line: 23, column: 36, scope: !467)
!508 = !DILocation(line: 23, column: 30, scope: !467)
!509 = !DILocation(line: 24, column: 11, scope: !467)
!510 = !DILocation(line: 24, column: 5, scope: !467)
!511 = !DILocation(line: 24, column: 36, scope: !467)
!512 = !DILocation(line: 24, column: 30, scope: !467)
!513 = !DILocation(line: 25, column: 11, scope: !467)
!514 = !DILocation(line: 25, column: 5, scope: !467)
!515 = !DILocation(line: 25, column: 36, scope: !467)
!516 = !DILocation(line: 25, column: 30, scope: !467)
!517 = !DILocation(line: 26, column: 11, scope: !467)
!518 = !DILocation(line: 26, column: 5, scope: !467)
!519 = !DILocation(line: 26, column: 36, scope: !467)
!520 = !DILocation(line: 26, column: 30, scope: !467)
!521 = !DILocation(line: 27, column: 11, scope: !467)
!522 = !DILocation(line: 27, column: 5, scope: !467)
!523 = !DILocation(line: 27, column: 36, scope: !467)
!524 = !DILocation(line: 27, column: 30, scope: !467)
!525 = !DILocation(line: 28, column: 11, scope: !467)
!526 = !DILocation(line: 28, column: 5, scope: !467)
!527 = !DILocation(line: 28, column: 36, scope: !467)
!528 = !DILocation(line: 28, column: 30, scope: !467)
!529 = !DILocation(line: 29, column: 11, scope: !467)
!530 = !DILocation(line: 29, column: 5, scope: !467)
!531 = !DILocation(line: 29, column: 36, scope: !467)
!532 = !DILocation(line: 29, column: 30, scope: !467)
!533 = !DILocation(line: 30, column: 11, scope: !467)
!534 = !DILocation(line: 30, column: 5, scope: !467)
!535 = !DILocation(line: 31, column: 3, scope: !467)
!536 = distinct !DISubprogram(name: "_gcry_mpi_test_bit", scope: !4, file: !4, line: 73, type: !537, scopeLine: 74, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !3, retainedNodes: !2)
!537 = !DISubroutineType(types: !538)
!538 = !{!34, !395, !12}
!539 = !DILocalVariable(name: "a", arg: 1, scope: !536, file: !4, line: 73, type: !395)
!540 = !DILocation(line: 0, scope: !536)
!541 = !DILocalVariable(name: "n", arg: 2, scope: !536, file: !4, line: 73, type: !12)
!542 = !DILocation(line: 78, column: 16, scope: !536)
!543 = !DILocalVariable(name: "limbno", scope: !536, file: !4, line: 75, type: !12)
!544 = !DILocation(line: 79, column: 16, scope: !536)
!545 = !DILocalVariable(name: "bitno", scope: !536, file: !4, line: 75, type: !12)
!546 = !DILocation(line: 81, column: 22, scope: !547)
!547 = distinct !DILexicalBlock(scope: !536, file: !4, line: 81, column: 9)
!548 = !DILocation(line: 81, column: 16, scope: !547)
!549 = !DILocation(line: 81, column: 9, scope: !536)
!550 = !DILocation(line: 82, column: 2, scope: !547)
!551 = !DILocation(line: 83, column: 15, scope: !536)
!552 = !DILocation(line: 83, column: 12, scope: !536)
!553 = !DILocalVariable(name: "limb", scope: !536, file: !4, line: 76, type: !6)
!554 = !DILocation(line: 84, column: 30, scope: !536)
!555 = !DILocation(line: 84, column: 18, scope: !536)
!556 = !DILocation(line: 84, column: 12, scope: !536)
!557 = !DILocation(line: 84, column: 5, scope: !536)
!558 = !DILocation(line: 85, column: 1, scope: !536)
!559 = distinct !DISubprogram(name: "_gcry_mpi_set_ui", scope: !4, file: !4, line: 90, type: !560, scopeLine: 91, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !3, retainedNodes: !2)
!560 = !DISubroutineType(types: !561)
!561 = !{null, !395, !383}
!562 = !DILocalVariable(name: "w", arg: 1, scope: !559, file: !4, line: 90, type: !395)
!563 = !DILocation(line: 0, scope: !559)
!564 = !DILocalVariable(name: "u", arg: 2, scope: !559, file: !4, line: 90, type: !383)
!565 = !DILocation(line: 94, column: 13, scope: !559)
!566 = !DILocation(line: 94, column: 6, scope: !559)
!567 = !DILocation(line: 94, column: 3, scope: !559)
!568 = !DILocation(line: 94, column: 11, scope: !559)
!569 = !DILocalVariable(name: "i", scope: !559, file: !4, line: 92, type: !34)
!570 = !DILocation(line: 95, column: 8, scope: !571)
!571 = distinct !DILexicalBlock(scope: !559, file: !4, line: 95, column: 3)
!572 = !DILocation(line: 0, scope: !571)
!573 = !DILocation(line: 95, column: 22, scope: !574)
!574 = distinct !DILexicalBlock(scope: !571, file: !4, line: 95, column: 3)
!575 = !DILocation(line: 95, column: 17, scope: !574)
!576 = !DILocation(line: 95, column: 3, scope: !571)
!577 = !DILocation(line: 96, column: 8, scope: !574)
!578 = !DILocation(line: 96, column: 5, scope: !574)
!579 = !DILocation(line: 96, column: 13, scope: !574)
!580 = !DILocation(line: 95, column: 32, scope: !574)
!581 = !DILocation(line: 95, column: 3, scope: !574)
!582 = distinct !{!582, !576, !583, !82}
!583 = !DILocation(line: 96, column: 15, scope: !571)
!584 = !DILocation(line: 97, column: 15, scope: !559)
!585 = !DILocation(line: 97, column: 6, scope: !559)
!586 = !DILocation(line: 97, column: 13, scope: !559)
!587 = !DILocation(line: 98, column: 6, scope: !559)
!588 = !DILocation(line: 98, column: 11, scope: !559)
!589 = !DILocation(line: 99, column: 6, scope: !559)
!590 = !DILocation(line: 99, column: 12, scope: !559)
!591 = !DILocation(line: 100, column: 1, scope: !559)
!592 = distinct !DISubprogram(name: "_gcry_mpi_swap_cond", scope: !4, file: !4, line: 104, type: !593, scopeLine: 105, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !3, retainedNodes: !2)
!593 = !DISubroutineType(types: !594)
!594 = !{null, !395, !395, !383}
!595 = !DILocalVariable(name: "a", arg: 1, scope: !592, file: !4, line: 104, type: !395)
!596 = !DILocation(line: 0, scope: !592)
!597 = !DILocalVariable(name: "b", arg: 2, scope: !592, file: !4, line: 104, type: !395)
!598 = !DILocalVariable(name: "swap", arg: 3, scope: !592, file: !4, line: 104, type: !383)
!599 = !DILocation(line: 108, column: 37, scope: !592)
!600 = !DILocation(line: 108, column: 21, scope: !592)
!601 = !DILocalVariable(name: "mask", scope: !592, file: !4, line: 108, type: !6)
!602 = !DILocation(line: 111, column: 10, scope: !603)
!603 = distinct !DILexicalBlock(scope: !592, file: !4, line: 111, column: 7)
!604 = !DILocation(line: 111, column: 23, scope: !603)
!605 = !DILocation(line: 111, column: 18, scope: !603)
!606 = !DILocation(line: 111, column: 7, scope: !592)
!607 = !DILocation(line: 112, column: 17, scope: !603)
!608 = !DILocalVariable(name: "nlimbs", scope: !592, file: !4, line: 107, type: !34)
!609 = !DILocation(line: 112, column: 5, scope: !603)
!610 = !DILocation(line: 114, column: 17, scope: !603)
!611 = !DILocation(line: 0, scope: !603)
!612 = !DILocation(line: 115, column: 10, scope: !613)
!613 = distinct !DILexicalBlock(scope: !592, file: !4, line: 115, column: 7)
!614 = !DILocation(line: 115, column: 17, scope: !613)
!615 = !DILocation(line: 115, column: 26, scope: !613)
!616 = !DILocation(line: 115, column: 32, scope: !613)
!617 = !DILocation(line: 115, column: 39, scope: !613)
!618 = !DILocation(line: 115, column: 7, scope: !592)
!619 = !DILocation(line: 116, column: 5, scope: !613)
!620 = !DILocalVariable(name: "i", scope: !592, file: !4, line: 106, type: !34)
!621 = !DILocation(line: 118, column: 8, scope: !622)
!622 = distinct !DILexicalBlock(scope: !592, file: !4, line: 118, column: 3)
!623 = !DILocation(line: 0, scope: !622)
!624 = !DILocation(line: 118, column: 17, scope: !625)
!625 = distinct !DILexicalBlock(scope: !622, file: !4, line: 118, column: 3)
!626 = !DILocation(line: 118, column: 3, scope: !622)
!627 = !DILocation(line: 120, column: 22, scope: !628)
!628 = distinct !DILexicalBlock(scope: !625, file: !4, line: 119, column: 5)
!629 = !DILocation(line: 120, column: 19, scope: !628)
!630 = !DILocation(line: 120, column: 32, scope: !628)
!631 = !DILocation(line: 120, column: 29, scope: !628)
!632 = !DILocation(line: 120, column: 27, scope: !628)
!633 = !DILocation(line: 120, column: 16, scope: !628)
!634 = !DILocalVariable(name: "x", scope: !592, file: !4, line: 109, type: !6)
!635 = !DILocation(line: 121, column: 20, scope: !628)
!636 = !DILocation(line: 121, column: 17, scope: !628)
!637 = !DILocation(line: 121, column: 25, scope: !628)
!638 = !DILocation(line: 121, column: 10, scope: !628)
!639 = !DILocation(line: 121, column: 7, scope: !628)
!640 = !DILocation(line: 121, column: 15, scope: !628)
!641 = !DILocation(line: 122, column: 20, scope: !628)
!642 = !DILocation(line: 122, column: 17, scope: !628)
!643 = !DILocation(line: 122, column: 25, scope: !628)
!644 = !DILocation(line: 122, column: 10, scope: !628)
!645 = !DILocation(line: 122, column: 7, scope: !628)
!646 = !DILocation(line: 122, column: 15, scope: !628)
!647 = !DILocation(line: 123, column: 5, scope: !628)
!648 = !DILocation(line: 118, column: 28, scope: !625)
!649 = !DILocation(line: 118, column: 3, scope: !625)
!650 = distinct !{!650, !626, !651, !82}
!651 = !DILocation(line: 123, column: 5, scope: !622)
!652 = !DILocation(line: 125, column: 18, scope: !592)
!653 = !DILocation(line: 125, column: 30, scope: !592)
!654 = !DILocation(line: 125, column: 25, scope: !592)
!655 = !DILocation(line: 125, column: 12, scope: !592)
!656 = !DILocation(line: 126, column: 18, scope: !592)
!657 = !DILocation(line: 126, column: 25, scope: !592)
!658 = !DILocation(line: 126, column: 6, scope: !592)
!659 = !DILocation(line: 126, column: 13, scope: !592)
!660 = !DILocation(line: 127, column: 18, scope: !592)
!661 = !DILocation(line: 127, column: 25, scope: !592)
!662 = !DILocation(line: 127, column: 6, scope: !592)
!663 = !DILocation(line: 127, column: 13, scope: !592)
!664 = !DILocation(line: 129, column: 18, scope: !592)
!665 = !DILocation(line: 129, column: 28, scope: !592)
!666 = !DILocation(line: 129, column: 23, scope: !592)
!667 = !DILocation(line: 129, column: 12, scope: !592)
!668 = !DILocation(line: 130, column: 16, scope: !592)
!669 = !DILocation(line: 130, column: 21, scope: !592)
!670 = !DILocation(line: 130, column: 6, scope: !592)
!671 = !DILocation(line: 130, column: 11, scope: !592)
!672 = !DILocation(line: 131, column: 16, scope: !592)
!673 = !DILocation(line: 131, column: 21, scope: !592)
!674 = !DILocation(line: 131, column: 6, scope: !592)
!675 = !DILocation(line: 131, column: 11, scope: !592)
!676 = !DILocation(line: 132, column: 1, scope: !592)
!677 = distinct !DISubprogram(name: "mul_wrapper", scope: !14, file: !14, line: 4, type: !678, scopeLine: 4, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !2)
!678 = !DISubroutineType(types: !679)
!679 = !{null, !680, !695, !680}
!680 = !DIDerivedType(tag: DW_TAG_typedef, name: "mpi_point_t", file: !7, line: 36, baseType: !681)
!681 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !682, size: 64)
!682 = !DIDerivedType(tag: DW_TAG_typedef, name: "mpi_point_struct", file: !7, line: 35, baseType: !683)
!683 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "gcry_mpi_point", file: !7, line: 29, size: 576, elements: !684)
!684 = !{!685, !693, !694}
!685 = !DIDerivedType(tag: DW_TAG_member, name: "x", scope: !683, file: !7, line: 31, baseType: !686, size: 192)
!686 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "gcry_mpi", file: !7, line: 19, size: 192, elements: !687)
!687 = !{!688, !689, !690, !691, !692}
!688 = !DIDerivedType(tag: DW_TAG_member, name: "alloced", scope: !686, file: !7, line: 21, baseType: !34, size: 32)
!689 = !DIDerivedType(tag: DW_TAG_member, name: "nlimbs", scope: !686, file: !7, line: 22, baseType: !34, size: 32, offset: 32)
!690 = !DIDerivedType(tag: DW_TAG_member, name: "sign", scope: !686, file: !7, line: 23, baseType: !34, size: 32, offset: 64)
!691 = !DIDerivedType(tag: DW_TAG_member, name: "flags", scope: !686, file: !7, line: 24, baseType: !12, size: 32, offset: 96)
!692 = !DIDerivedType(tag: DW_TAG_member, name: "d", scope: !686, file: !7, line: 25, baseType: !39, size: 64, offset: 128)
!693 = !DIDerivedType(tag: DW_TAG_member, name: "y", scope: !683, file: !7, line: 32, baseType: !686, size: 192, offset: 192)
!694 = !DIDerivedType(tag: DW_TAG_member, name: "z", scope: !683, file: !7, line: 33, baseType: !686, size: 192, offset: 384)
!695 = !DIDerivedType(tag: DW_TAG_typedef, name: "gcry_mpi_t", file: !7, line: 27, baseType: !696)
!696 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !686, size: 64)
!697 = !DILocalVariable(name: "result", arg: 1, scope: !677, file: !14, line: 4, type: !680)
!698 = !DILocation(line: 0, scope: !677)
!699 = !DILocalVariable(name: "scalar", arg: 2, scope: !677, file: !14, line: 4, type: !695)
!700 = !DILocalVariable(name: "point", arg: 3, scope: !677, file: !14, line: 4, type: !680)
!701 = !DILocation(line: 5, column: 2, scope: !677)
!702 = !DILocation(line: 5, column: 2, scope: !703)
!703 = distinct !DILexicalBlock(scope: !704, file: !14, line: 5, column: 2)
!704 = distinct !DILexicalBlock(scope: !677, file: !14, line: 5, column: 2)
!705 = !DILocation(line: 5, column: 2, scope: !704)
!706 = !DILocation(line: 6, column: 2, scope: !677)
!707 = !DILocation(line: 6, column: 2, scope: !708)
!708 = distinct !DILexicalBlock(scope: !709, file: !14, line: 6, column: 2)
!709 = distinct !DILexicalBlock(scope: !677, file: !14, line: 6, column: 2)
!710 = !DILocation(line: 6, column: 2, scope: !709)
!711 = !DILocation(line: 7, column: 2, scope: !677)
!712 = !DILocation(line: 7, column: 2, scope: !713)
!713 = distinct !DILexicalBlock(scope: !714, file: !14, line: 7, column: 2)
!714 = distinct !DILexicalBlock(scope: !677, file: !14, line: 7, column: 2)
!715 = !DILocation(line: 7, column: 2, scope: !714)
!716 = !DILocation(line: 9, column: 12, scope: !677)
!717 = !DILocation(line: 9, column: 2, scope: !677)
!718 = !DILocation(line: 10, column: 12, scope: !677)
!719 = !DILocation(line: 10, column: 2, scope: !677)
!720 = !DILocation(line: 11, column: 12, scope: !677)
!721 = !DILocation(line: 11, column: 2, scope: !677)
!722 = !DILocation(line: 14, column: 34, scope: !677)
!723 = !DILocation(line: 14, column: 12, scope: !677)
!724 = !DILocation(line: 14, column: 2, scope: !677)
!725 = !DILocation(line: 15, column: 34, scope: !677)
!726 = !DILocation(line: 15, column: 12, scope: !677)
!727 = !DILocation(line: 15, column: 2, scope: !677)
!728 = !DILocation(line: 16, column: 34, scope: !677)
!729 = !DILocation(line: 16, column: 12, scope: !677)
!730 = !DILocation(line: 16, column: 2, scope: !677)
!731 = !DILocation(line: 17, column: 34, scope: !677)
!732 = !DILocation(line: 17, column: 12, scope: !677)
!733 = !DILocation(line: 17, column: 2, scope: !677)
!734 = !DILocation(line: 18, column: 2, scope: !677)
!735 = !DILocation(line: 18, column: 2, scope: !736)
!736 = distinct !DILexicalBlock(scope: !737, file: !14, line: 18, column: 2)
!737 = distinct !DILexicalBlock(scope: !677, file: !14, line: 18, column: 2)
!738 = !DILocation(line: 18, column: 2, scope: !737)
!739 = !DILocation(line: 19, column: 2, scope: !677)
!740 = !DILocation(line: 19, column: 2, scope: !741)
!741 = distinct !DILexicalBlock(scope: !742, file: !14, line: 19, column: 2)
!742 = distinct !DILexicalBlock(scope: !677, file: !14, line: 19, column: 2)
!743 = !DILocation(line: 19, column: 2, scope: !742)
!744 = !DILocation(line: 20, column: 2, scope: !677)
!745 = !DILocation(line: 20, column: 2, scope: !746)
!746 = distinct !DILexicalBlock(scope: !747, file: !14, line: 20, column: 2)
!747 = distinct !DILexicalBlock(scope: !677, file: !14, line: 20, column: 2)
!748 = !DILocation(line: 20, column: 2, scope: !747)
!749 = !DILocation(line: 23, column: 2, scope: !677)
!750 = !DILocation(line: 23, column: 2, scope: !751)
!751 = distinct !DILexicalBlock(scope: !752, file: !14, line: 23, column: 2)
!752 = distinct !DILexicalBlock(scope: !677, file: !14, line: 23, column: 2)
!753 = !DILocation(line: 23, column: 2, scope: !752)
!754 = !DILocation(line: 24, column: 2, scope: !677)
!755 = !DILocation(line: 24, column: 2, scope: !756)
!756 = distinct !DILexicalBlock(scope: !757, file: !14, line: 24, column: 2)
!757 = distinct !DILexicalBlock(scope: !677, file: !14, line: 24, column: 2)
!758 = !DILocation(line: 24, column: 2, scope: !757)
!759 = !DILocation(line: 27, column: 34, scope: !677)
!760 = !DILocation(line: 27, column: 36, scope: !677)
!761 = !DILocation(line: 27, column: 27, scope: !677)
!762 = !DILocation(line: 27, column: 12, scope: !677)
!763 = !DILocation(line: 27, column: 2, scope: !677)
!764 = !DILocation(line: 28, column: 34, scope: !677)
!765 = !DILocation(line: 28, column: 36, scope: !677)
!766 = !DILocation(line: 28, column: 27, scope: !677)
!767 = !DILocation(line: 28, column: 12, scope: !677)
!768 = !DILocation(line: 28, column: 2, scope: !677)
!769 = !DILocation(line: 29, column: 34, scope: !677)
!770 = !DILocation(line: 29, column: 36, scope: !677)
!771 = !DILocation(line: 29, column: 27, scope: !677)
!772 = !DILocation(line: 29, column: 12, scope: !677)
!773 = !DILocation(line: 29, column: 2, scope: !677)
!774 = !DILocation(line: 32, column: 34, scope: !677)
!775 = !DILocation(line: 32, column: 36, scope: !677)
!776 = !DILocation(line: 32, column: 12, scope: !677)
!777 = !DILocation(line: 32, column: 2, scope: !677)
!778 = !DILocation(line: 33, column: 34, scope: !677)
!779 = !DILocation(line: 33, column: 36, scope: !677)
!780 = !DILocation(line: 33, column: 12, scope: !677)
!781 = !DILocation(line: 33, column: 2, scope: !677)
!782 = !DILocation(line: 34, column: 34, scope: !677)
!783 = !DILocation(line: 34, column: 36, scope: !677)
!784 = !DILocation(line: 34, column: 12, scope: !677)
!785 = !DILocation(line: 34, column: 2, scope: !677)
!786 = !DILocation(line: 35, column: 2, scope: !677)
!787 = !DILocation(line: 35, column: 2, scope: !788)
!788 = distinct !DILexicalBlock(scope: !789, file: !14, line: 35, column: 2)
!789 = distinct !DILexicalBlock(scope: !677, file: !14, line: 35, column: 2)
!790 = !DILocation(line: 35, column: 2, scope: !789)
!791 = !DILocation(line: 36, column: 2, scope: !677)
!792 = !DILocation(line: 36, column: 2, scope: !793)
!793 = distinct !DILexicalBlock(scope: !794, file: !14, line: 36, column: 2)
!794 = distinct !DILexicalBlock(scope: !677, file: !14, line: 36, column: 2)
!795 = !DILocation(line: 36, column: 2, scope: !794)
!796 = !DILocation(line: 37, column: 2, scope: !677)
!797 = !DILocation(line: 37, column: 2, scope: !798)
!798 = distinct !DILexicalBlock(scope: !799, file: !14, line: 37, column: 2)
!799 = distinct !DILexicalBlock(scope: !677, file: !14, line: 37, column: 2)
!800 = !DILocation(line: 37, column: 2, scope: !799)
!801 = !DILocation(line: 39, column: 2, scope: !677)
!802 = !DILocation(line: 40, column: 1, scope: !677)
!803 = distinct !DISubprogram(name: "mul_wrapper_t", scope: !14, file: !14, line: 46, type: !804, scopeLine: 46, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !2)
!804 = !DISubroutineType(types: !805)
!805 = !{null}
!806 = !DILocalVariable(name: "s", scope: !803, file: !14, line: 47, type: !686)
!807 = !DILocation(line: 47, column: 18, scope: !803)
!808 = !DILocation(line: 47, column: 22, scope: !803)
!809 = !DILocalVariable(name: "p", scope: !803, file: !14, line: 48, type: !682)
!810 = !DILocation(line: 48, column: 19, scope: !803)
!811 = !DILocation(line: 48, column: 23, scope: !803)
!812 = !DILocalVariable(name: "r", scope: !803, file: !14, line: 49, type: !682)
!813 = !DILocation(line: 49, column: 19, scope: !803)
!814 = !DILocation(line: 49, column: 23, scope: !803)
!815 = !DILocation(line: 50, column: 2, scope: !803)
!816 = !DILocation(line: 51, column: 1, scope: !803)
