; ModuleID = 'decrypt.ll'
source_filename = "llvm-link"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

%struct.toy_key = type { i64, [4 x i8], i32, i32 }
%struct.smack_value = type { i8* }

@.str = private unnamed_addr constant [8 x i8] c"x && sk\00", align 1
@.str.1 = private unnamed_addr constant [18 x i8] c"../src/toy_priv.c\00", align 1
@__PRETTY_FUNCTION__.toy_rsa_private = private unnamed_addr constant [59 x i8] c"uint32_t toy_rsa_private(unsigned char *, const toy_key *)\00", align 1

; Function Attrs: noinline nounwind uwtable
define dso_local void @decrypt_wrapper(i8* %0, %struct.toy_key* %1) #0 !dbg !21 {
  call void @llvm.dbg.value(metadata i8* %0, metadata !41, metadata !DIExpression()), !dbg !42
  call void @llvm.dbg.value(metadata %struct.toy_key* %1, metadata !43, metadata !DIExpression()), !dbg !42
  %3 = call %struct.smack_value* (i8*, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i8*, ...)*)(i8* %0), !dbg !44
  call void @public_in(%struct.smack_value* %3), !dbg !45
  %4 = call %struct.smack_value* @__SMACK_values(i8* %0, i32 2), !dbg !46
  call void @public_in(%struct.smack_value* %4), !dbg !47
  %5 = call %struct.smack_value* (%struct.toy_key*, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (%struct.toy_key*, ...)*)(%struct.toy_key* %1), !dbg !48
  call void @public_in(%struct.smack_value* %5), !dbg !49
  %6 = getelementptr inbounds %struct.toy_key, %struct.toy_key* %1, i32 0, i32 0, !dbg !50
  %7 = load i64, i64* %6, align 8, !dbg !50
  %8 = call %struct.smack_value* (i64, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i64, ...)*)(i64 %7), !dbg !51
  call void @public_in(%struct.smack_value* %8), !dbg !52
  %9 = getelementptr inbounds %struct.toy_key, %struct.toy_key* %1, i32 0, i32 2, !dbg !53
  %10 = load i32, i32* %9, align 4, !dbg !53
  %11 = call %struct.smack_value* (i32, ...) bitcast (%struct.smack_value* (...)* @__SMACK_value to %struct.smack_value* (i32, ...)*)(i32 %10), !dbg !54
  call void @public_in(%struct.smack_value* %11), !dbg !55
  %12 = call i32 @toy_rsa_private(i8* %0, %struct.toy_key* %1), !dbg !56
  ret void, !dbg !57
}

; Function Attrs: nofree nosync nounwind readnone speculatable willreturn
declare void @llvm.dbg.declare(metadata, metadata, metadata) #1

declare dso_local %struct.smack_value* @__SMACK_value(...) #2

declare dso_local void @public_in(%struct.smack_value*) #2

declare dso_local %struct.smack_value* @__SMACK_values(i8*, i32) #2

; Function Attrs: noinline nounwind uwtable
define dso_local void @decrypt_wrapper_t() #0 !dbg !58 {
  %1 = alloca %struct.toy_key, align 8
  %2 = call i8* (...) @getx(), !dbg !61
  call void @llvm.dbg.value(metadata i8* %2, metadata !62, metadata !DIExpression()), !dbg !63
  call void @llvm.dbg.declare(metadata %struct.toy_key* %1, metadata !64, metadata !DIExpression()), !dbg !65
  call void (%struct.toy_key*, ...) @getkey(%struct.toy_key* sret(%struct.toy_key) align 8 %1), !dbg !66
  call void @llvm.dbg.value(metadata %struct.toy_key* %1, metadata !67, metadata !DIExpression()), !dbg !63
  %3 = call i32 @toy_rsa_private(i8* %2, %struct.toy_key* %1), !dbg !69
  ret void, !dbg !70
}

declare dso_local i8* @getx(...) #2

declare dso_local void @getkey(%struct.toy_key* sret(%struct.toy_key) align 8, ...) #2

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @toy_mulmod(i32 %0, i32 %1, i32 %2) #0 !dbg !71 {
  call void @llvm.dbg.value(metadata i32 %0, metadata !74, metadata !DIExpression()), !dbg !75
  call void @llvm.dbg.value(metadata i32 %1, metadata !76, metadata !DIExpression()), !dbg !75
  call void @llvm.dbg.value(metadata i32 %2, metadata !77, metadata !DIExpression()), !dbg !75
  %4 = zext i32 %0 to i64, !dbg !78
  %5 = zext i32 %1 to i64, !dbg !79
  %6 = mul i64 %4, %5, !dbg !80
  %7 = zext i32 %2 to i64, !dbg !81
  %8 = urem i64 %6, %7, !dbg !82
  %9 = trunc i64 %8 to i32, !dbg !83
  ret i32 %9, !dbg !84
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @toy_modpow(i32 %0, i32 %1, i32 %2) #0 !dbg !85 {
  call void @llvm.dbg.value(metadata i32 %0, metadata !86, metadata !DIExpression()), !dbg !87
  call void @llvm.dbg.value(metadata i32 %1, metadata !88, metadata !DIExpression()), !dbg !87
  call void @llvm.dbg.value(metadata i32 %2, metadata !89, metadata !DIExpression()), !dbg !87
  call void @llvm.dbg.value(metadata i32 1, metadata !90, metadata !DIExpression()), !dbg !87
  call void @llvm.dbg.value(metadata i32 0, metadata !91, metadata !DIExpression()), !dbg !87
  call void @llvm.dbg.value(metadata i32 31, metadata !92, metadata !DIExpression()), !dbg !87
  br label %4, !dbg !94

4:                                                ; preds = %18, %3
  %.02 = phi i32 [ 1, %3 ], [ %.2, %18 ], !dbg !96
  %.01 = phi i32 [ 0, %3 ], [ %9, %18 ], !dbg !87
  %.0 = phi i32 [ 31, %3 ], [ %19, %18 ], !dbg !97
  call void @llvm.dbg.value(metadata i32 %.0, metadata !92, metadata !DIExpression()), !dbg !87
  call void @llvm.dbg.value(metadata i32 %.01, metadata !91, metadata !DIExpression()), !dbg !87
  call void @llvm.dbg.value(metadata i32 %.02, metadata !90, metadata !DIExpression()), !dbg !87
  %5 = icmp sge i32 %.0, 0, !dbg !98
  br i1 %5, label %6, label %20, !dbg !100

6:                                                ; preds = %4
  %7 = lshr i32 %1, %.0, !dbg !101
  %8 = and i32 %7, 1, !dbg !103
  call void @llvm.dbg.value(metadata i32 %8, metadata !104, metadata !DIExpression()), !dbg !87
  %9 = or i32 %.01, %8, !dbg !105
  call void @llvm.dbg.value(metadata i32 %9, metadata !91, metadata !DIExpression()), !dbg !87
  %10 = icmp eq i32 %9, 0, !dbg !106
  br i1 %10, label %11, label %12, !dbg !108

11:                                               ; preds = %6
  br label %18, !dbg !109

12:                                               ; preds = %6
  %13 = call i32 @toy_mulmod(i32 %.02, i32 %.02, i32 %2), !dbg !110
  call void @llvm.dbg.value(metadata i32 %13, metadata !90, metadata !DIExpression()), !dbg !87
  %14 = icmp ne i32 %8, 0, !dbg !111
  br i1 %14, label %15, label %17, !dbg !113

15:                                               ; preds = %12
  %16 = call i32 @toy_mulmod(i32 %13, i32 %0, i32 %2), !dbg !114
  call void @llvm.dbg.value(metadata i32 %16, metadata !90, metadata !DIExpression()), !dbg !87
  br label %17, !dbg !115

17:                                               ; preds = %15, %12
  %.1 = phi i32 [ %16, %15 ], [ %13, %12 ], !dbg !116
  call void @llvm.dbg.value(metadata i32 %.1, metadata !90, metadata !DIExpression()), !dbg !87
  br label %18, !dbg !117

18:                                               ; preds = %17, %11
  %.2 = phi i32 [ %.02, %11 ], [ %.1, %17 ], !dbg !87
  call void @llvm.dbg.value(metadata i32 %.2, metadata !90, metadata !DIExpression()), !dbg !87
  %19 = add nsw i32 %.0, -1, !dbg !118
  call void @llvm.dbg.value(metadata i32 %19, metadata !92, metadata !DIExpression()), !dbg !87
  br label %4, !dbg !119, !llvm.loop !120

20:                                               ; preds = %4
  ret i32 %.02, !dbg !123
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @toy_rsa_private(i8* %0, %struct.toy_key* %1) #0 !dbg !124 {
  call void @llvm.dbg.value(metadata i8* %0, metadata !136, metadata !DIExpression()), !dbg !137
  call void @llvm.dbg.value(metadata %struct.toy_key* %1, metadata !138, metadata !DIExpression()), !dbg !137
  %3 = icmp ne i8* %0, null, !dbg !139
  br i1 %3, label %4, label %7, !dbg !139

4:                                                ; preds = %2
  %5 = icmp ne %struct.toy_key* %1, null, !dbg !139
  br i1 %5, label %6, label %7, !dbg !142

6:                                                ; preds = %4
  br label %8, !dbg !142

7:                                                ; preds = %4, %2
  call void @__assert_fail(i8* getelementptr inbounds ([8 x i8], [8 x i8]* @.str, i64 0, i64 0), i8* getelementptr inbounds ([18 x i8], [18 x i8]* @.str.1, i64 0, i64 0), i32 12, i8* getelementptr inbounds ([59 x i8], [59 x i8]* @__PRETTY_FUNCTION__.toy_rsa_private, i64 0, i64 0)) #4, !dbg !139
  unreachable, !dbg !139

8:                                                ; preds = %6
  %9 = getelementptr inbounds i8, i8* %0, i64 0, !dbg !143
  %10 = load i8, i8* %9, align 1, !dbg !143
  %11 = zext i8 %10 to i32, !dbg !143
  %12 = icmp eq i32 %11, 0, !dbg !145
  br i1 %12, label %13, label %14, !dbg !146

13:                                               ; preds = %8
  br label %53, !dbg !147

14:                                               ; preds = %8
  %15 = getelementptr inbounds %struct.toy_key, %struct.toy_key* %1, i32 0, i32 0, !dbg !148
  %16 = load i64, i64* %15, align 8, !dbg !148
  call void @llvm.dbg.value(metadata i64 %16, metadata !149, metadata !DIExpression()), !dbg !137
  %17 = icmp ugt i64 %16, 4, !dbg !150
  br i1 %17, label %18, label %19, !dbg !152

18:                                               ; preds = %14
  br label %53, !dbg !153

19:                                               ; preds = %14
  %20 = getelementptr inbounds %struct.toy_key, %struct.toy_key* %1, i32 0, i32 1, !dbg !154
  %21 = getelementptr inbounds [4 x i8], [4 x i8]* %20, i64 0, i64 0, !dbg !155
  call void @llvm.dbg.value(metadata i8* %21, metadata !156, metadata !DIExpression()), !dbg !137
  br label %22, !dbg !159

22:                                               ; preds = %30, %19
  %.02 = phi i8* [ %21, %19 ], [ %31, %30 ], !dbg !137
  %.01 = phi i64 [ %16, %19 ], [ %32, %30 ], !dbg !137
  call void @llvm.dbg.value(metadata i64 %.01, metadata !149, metadata !DIExpression()), !dbg !137
  call void @llvm.dbg.value(metadata i8* %.02, metadata !156, metadata !DIExpression()), !dbg !137
  %23 = icmp ugt i64 %.01, 0, !dbg !160
  br i1 %23, label %24, label %28, !dbg !161

24:                                               ; preds = %22
  %25 = load i8, i8* %.02, align 1, !dbg !162
  %26 = zext i8 %25 to i32, !dbg !162
  %27 = icmp eq i32 %26, 0, !dbg !163
  br label %28

28:                                               ; preds = %24, %22
  %29 = phi i1 [ false, %22 ], [ %27, %24 ], !dbg !137
  br i1 %29, label %30, label %33, !dbg !159

30:                                               ; preds = %28
  %31 = getelementptr inbounds i8, i8* %.02, i32 1, !dbg !164
  call void @llvm.dbg.value(metadata i8* %31, metadata !156, metadata !DIExpression()), !dbg !137
  %32 = add i64 %.01, -1, !dbg !166
  call void @llvm.dbg.value(metadata i64 %32, metadata !149, metadata !DIExpression()), !dbg !137
  br label %22, !dbg !159, !llvm.loop !167

33:                                               ; preds = %28
  %34 = getelementptr inbounds %struct.toy_key, %struct.toy_key* %1, i32 0, i32 3, !dbg !169
  %35 = load i32, i32* %34, align 8, !dbg !169
  call void @llvm.dbg.value(metadata i32 %35, metadata !170, metadata !DIExpression()), !dbg !137
  %36 = getelementptr inbounds i8, i8* %0, i64 0, !dbg !171
  %37 = load i8, i8* %36, align 1, !dbg !171
  %38 = zext i8 %37 to i32, !dbg !172
  %39 = shl i32 %38, 8, !dbg !173
  %40 = getelementptr inbounds i8, i8* %0, i64 1, !dbg !174
  %41 = load i8, i8* %40, align 1, !dbg !174
  %42 = zext i8 %41 to i32, !dbg !174
  %43 = or i32 %39, %42, !dbg !175
  call void @llvm.dbg.value(metadata i32 %43, metadata !176, metadata !DIExpression()), !dbg !137
  %44 = getelementptr inbounds %struct.toy_key, %struct.toy_key* %1, i32 0, i32 2, !dbg !177
  %45 = load i32, i32* %44, align 4, !dbg !177
  %46 = call i32 @toy_modpow(i32 %43, i32 %35, i32 %45), !dbg !178
  call void @llvm.dbg.value(metadata i32 %46, metadata !179, metadata !DIExpression()), !dbg !137
  %47 = sub i32 %35, %35, !dbg !180
  call void @llvm.dbg.value(metadata i32 %47, metadata !181, metadata !DIExpression()), !dbg !137
  %48 = zext i32 %47 to i64, !dbg !182
  %49 = getelementptr inbounds i8, i8* %0, i64 %48, !dbg !182
  %50 = load i8, i8* %49, align 1, !dbg !182
  %51 = zext i8 %50 to i32, !dbg !182
  %52 = add i32 %46, %51, !dbg !183
  br label %53, !dbg !184

53:                                               ; preds = %33, %18, %13
  %.0 = phi i32 [ 0, %13 ], [ 0, %18 ], [ %52, %33 ], !dbg !137
  ret i32 %.0, !dbg !185
}

; Function Attrs: noreturn nounwind
declare dso_local void @__assert_fail(i8*, i8*, i32, i8*) #3

; Function Attrs: nofree nosync nounwind readnone speculatable willreturn
declare void @llvm.dbg.value(metadata, metadata, metadata) #1

attributes #0 = { noinline nounwind uwtable "disable-tail-calls"="false" "frame-pointer"="all" "less-precise-fpmad"="false" "min-legal-vector-width"="0" "no-infs-fp-math"="false" "no-jump-tables"="false" "no-nans-fp-math"="false" "no-signed-zeros-fp-math"="false" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" "unsafe-fp-math"="false" "use-soft-float"="false" }
attributes #1 = { nofree nosync nounwind readnone speculatable willreturn }
attributes #2 = { "disable-tail-calls"="false" "frame-pointer"="all" "less-precise-fpmad"="false" "no-infs-fp-math"="false" "no-nans-fp-math"="false" "no-signed-zeros-fp-math"="false" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" "unsafe-fp-math"="false" "use-soft-float"="false" }
attributes #3 = { noreturn nounwind "disable-tail-calls"="false" "frame-pointer"="all" "less-precise-fpmad"="false" "no-infs-fp-math"="false" "no-nans-fp-math"="false" "no-signed-zeros-fp-math"="false" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" "unsafe-fp-math"="false" "use-soft-float"="false" }
attributes #4 = { noreturn nounwind }

!llvm.dbg.cu = !{!0, !3, !14}
!llvm.ident = !{!17, !17, !17}
!llvm.module.flags = !{!18, !19, !20}

!0 = distinct !DICompileUnit(language: DW_LANG_C99, file: !1, producer: "clang version 12.0.1 (https://github.com/conda-forge/clangdev-feedstock d44358f44aef33e9fa7c5f93e2481ee8f1a04ab6)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, enums: !2, splitDebugInlining: false, nameTableKind: None)
!1 = !DIFile(filename: "decrypt.c", directory: "/home/ac7240/Documents/assignments/CT_Prover/bech/toy/RSA")
!2 = !{}
!3 = distinct !DICompileUnit(language: DW_LANG_C99, file: !4, producer: "clang version 12.0.1 (https://github.com/conda-forge/clangdev-feedstock d44358f44aef33e9fa7c5f93e2481ee8f1a04ab6)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, enums: !2, retainedTypes: !5, splitDebugInlining: false, nameTableKind: None)
!4 = !DIFile(filename: "../src/toy_modpow.c", directory: "/home/ac7240/Documents/assignments/CT_Prover/bech/toy/RSA")
!5 = !{!6, !11}
!6 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint32_t", file: !7, line: 26, baseType: !8)
!7 = !DIFile(filename: "miniforge3/envs/ctprover/x86_64-conda-linux-gnu/sysroot/usr/include/bits/stdint-uintn.h", directory: "/home/ac7240")
!8 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint32_t", file: !9, line: 42, baseType: !10)
!9 = !DIFile(filename: "miniforge3/envs/ctprover/x86_64-conda-linux-gnu/sysroot/usr/include/bits/types.h", directory: "/home/ac7240")
!10 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!11 = !DIDerivedType(tag: DW_TAG_typedef, name: "uint64_t", file: !7, line: 27, baseType: !12)
!12 = !DIDerivedType(tag: DW_TAG_typedef, name: "__uint64_t", file: !9, line: 45, baseType: !13)
!13 = !DIBasicType(name: "long unsigned int", size: 64, encoding: DW_ATE_unsigned)
!14 = distinct !DICompileUnit(language: DW_LANG_C99, file: !15, producer: "clang version 12.0.1 (https://github.com/conda-forge/clangdev-feedstock d44358f44aef33e9fa7c5f93e2481ee8f1a04ab6)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, enums: !2, retainedTypes: !16, splitDebugInlining: false, nameTableKind: None)
!15 = !DIFile(filename: "../src/toy_priv.c", directory: "/home/ac7240/Documents/assignments/CT_Prover/bech/toy/RSA")
!16 = !{!6}
!17 = !{!"clang version 12.0.1 (https://github.com/conda-forge/clangdev-feedstock d44358f44aef33e9fa7c5f93e2481ee8f1a04ab6)"}
!18 = !{i32 7, !"Dwarf Version", i32 4}
!19 = !{i32 2, !"Debug Info Version", i32 3}
!20 = !{i32 1, !"wchar_size", i32 4}
!21 = distinct !DISubprogram(name: "decrypt_wrapper", scope: !1, file: !1, line: 3, type: !22, scopeLine: 3, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !0, retainedNodes: !2)
!22 = !DISubroutineType(types: !23)
!23 = !{null, !24, !26}
!24 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !25, size: 64)
!25 = !DIBasicType(name: "unsigned char", size: 8, encoding: DW_ATE_unsigned_char)
!26 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !27, size: 64)
!27 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !28)
!28 = !DIDerivedType(tag: DW_TAG_typedef, name: "toy_key", file: !29, line: 14, baseType: !30)
!29 = !DIFile(filename: "../src/toy.h", directory: "/home/ac7240/Documents/assignments/CT_Prover/bech/toy/RSA")
!30 = distinct !DICompositeType(tag: DW_TAG_structure_type, file: !29, line: 9, size: 192, elements: !31)
!31 = !{!32, !35, !39, !40}
!32 = !DIDerivedType(tag: DW_TAG_member, name: "plen", scope: !30, file: !29, line: 10, baseType: !33, size: 64)
!33 = !DIDerivedType(tag: DW_TAG_typedef, name: "size_t", file: !34, line: 46, baseType: !13)
!34 = !DIFile(filename: "miniforge3/envs/ctprover/lib/clang/12.0.1/include/stddef.h", directory: "/home/ac7240")
!35 = !DIDerivedType(tag: DW_TAG_member, name: "p", scope: !30, file: !29, line: 11, baseType: !36, size: 32, offset: 64)
!36 = !DICompositeType(tag: DW_TAG_array_type, baseType: !25, size: 32, elements: !37)
!37 = !{!38}
!38 = !DISubrange(count: 4)
!39 = !DIDerivedType(tag: DW_TAG_member, name: "n", scope: !30, file: !29, line: 12, baseType: !6, size: 32, offset: 96)
!40 = !DIDerivedType(tag: DW_TAG_member, name: "d", scope: !30, file: !29, line: 13, baseType: !6, size: 32, offset: 128)
!41 = !DILocalVariable(name: "x", arg: 1, scope: !21, file: !1, line: 3, type: !24)
!42 = !DILocation(line: 0, scope: !21)
!43 = !DILocalVariable(name: "sk", arg: 2, scope: !21, file: !1, line: 3, type: !26)
!44 = !DILocation(line: 4, column: 12, scope: !21)
!45 = !DILocation(line: 4, column: 2, scope: !21)
!46 = !DILocation(line: 5, column: 12, scope: !21)
!47 = !DILocation(line: 5, column: 2, scope: !21)
!48 = !DILocation(line: 7, column: 12, scope: !21)
!49 = !DILocation(line: 7, column: 2, scope: !21)
!50 = !DILocation(line: 8, column: 30, scope: !21)
!51 = !DILocation(line: 8, column: 12, scope: !21)
!52 = !DILocation(line: 8, column: 2, scope: !21)
!53 = !DILocation(line: 9, column: 30, scope: !21)
!54 = !DILocation(line: 9, column: 12, scope: !21)
!55 = !DILocation(line: 9, column: 2, scope: !21)
!56 = !DILocation(line: 12, column: 2, scope: !21)
!57 = !DILocation(line: 13, column: 1, scope: !21)
!58 = distinct !DISubprogram(name: "decrypt_wrapper_t", scope: !1, file: !1, line: 18, type: !59, scopeLine: 18, spFlags: DISPFlagDefinition, unit: !0, retainedNodes: !2)
!59 = !DISubroutineType(types: !60)
!60 = !{null}
!61 = !DILocation(line: 19, column: 21, scope: !58)
!62 = !DILocalVariable(name: "x", scope: !58, file: !1, line: 19, type: !24)
!63 = !DILocation(line: 0, scope: !58)
!64 = !DILocalVariable(name: "k", scope: !58, file: !1, line: 20, type: !28)
!65 = !DILocation(line: 20, column: 10, scope: !58)
!66 = !DILocation(line: 20, column: 14, scope: !58)
!67 = !DILocalVariable(name: "sk", scope: !58, file: !1, line: 21, type: !68)
!68 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !28, size: 64)
!69 = !DILocation(line: 22, column: 2, scope: !58)
!70 = !DILocation(line: 23, column: 1, scope: !58)
!71 = distinct !DISubprogram(name: "toy_mulmod", scope: !4, file: !4, line: 4, type: !72, scopeLine: 5, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !3, retainedNodes: !2)
!72 = !DISubroutineType(types: !73)
!73 = !{!6, !6, !6, !6}
!74 = !DILocalVariable(name: "a", arg: 1, scope: !71, file: !4, line: 4, type: !6)
!75 = !DILocation(line: 0, scope: !71)
!76 = !DILocalVariable(name: "b", arg: 2, scope: !71, file: !4, line: 4, type: !6)
!77 = !DILocalVariable(name: "n", arg: 3, scope: !71, file: !4, line: 4, type: !6)
!78 = !DILocation(line: 6, column: 21, scope: !71)
!79 = !DILocation(line: 6, column: 35, scope: !71)
!80 = !DILocation(line: 6, column: 33, scope: !71)
!81 = !DILocation(line: 6, column: 40, scope: !71)
!82 = !DILocation(line: 6, column: 38, scope: !71)
!83 = !DILocation(line: 6, column: 9, scope: !71)
!84 = !DILocation(line: 6, column: 2, scope: !71)
!85 = distinct !DISubprogram(name: "toy_modpow", scope: !4, file: !4, line: 11, type: !72, scopeLine: 12, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !3, retainedNodes: !2)
!86 = !DILocalVariable(name: "base", arg: 1, scope: !85, file: !4, line: 11, type: !6)
!87 = !DILocation(line: 0, scope: !85)
!88 = !DILocalVariable(name: "e", arg: 2, scope: !85, file: !4, line: 11, type: !6)
!89 = !DILocalVariable(name: "n", arg: 3, scope: !85, file: !4, line: 11, type: !6)
!90 = !DILocalVariable(name: "r", scope: !85, file: !4, line: 13, type: !6)
!91 = !DILocalVariable(name: "state", scope: !85, file: !4, line: 13, type: !6)
!92 = !DILocalVariable(name: "k", scope: !85, file: !4, line: 14, type: !93)
!93 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!94 = !DILocation(line: 16, column: 7, scope: !95)
!95 = distinct !DILexicalBlock(scope: !85, file: !4, line: 16, column: 2)
!96 = !DILocation(line: 13, column: 11, scope: !85)
!97 = !DILocation(line: 0, scope: !95)
!98 = !DILocation(line: 16, column: 17, scope: !99)
!99 = distinct !DILexicalBlock(scope: !95, file: !4, line: 16, column: 2)
!100 = !DILocation(line: 16, column: 2, scope: !95)
!101 = !DILocation(line: 17, column: 11, scope: !102)
!102 = distinct !DILexicalBlock(scope: !99, file: !4, line: 16, column: 29)
!103 = !DILocation(line: 17, column: 17, scope: !102)
!104 = !DILocalVariable(name: "ei", scope: !85, file: !4, line: 13, type: !6)
!105 = !DILocation(line: 18, column: 9, scope: !102)
!106 = !DILocation(line: 20, column: 13, scope: !107)
!107 = distinct !DILexicalBlock(scope: !102, file: !4, line: 20, column: 7)
!108 = !DILocation(line: 20, column: 7, scope: !102)
!109 = !DILocation(line: 21, column: 4, scope: !107)
!110 = !DILocation(line: 22, column: 7, scope: !102)
!111 = !DILocation(line: 24, column: 10, scope: !112)
!112 = distinct !DILexicalBlock(scope: !102, file: !4, line: 24, column: 7)
!113 = !DILocation(line: 24, column: 7, scope: !102)
!114 = !DILocation(line: 25, column: 8, scope: !112)
!115 = !DILocation(line: 25, column: 4, scope: !112)
!116 = !DILocation(line: 0, scope: !102)
!117 = !DILocation(line: 26, column: 2, scope: !102)
!118 = !DILocation(line: 16, column: 25, scope: !99)
!119 = !DILocation(line: 16, column: 2, scope: !99)
!120 = distinct !{!120, !100, !121, !122}
!121 = !DILocation(line: 26, column: 2, scope: !95)
!122 = !{!"llvm.loop.mustprogress"}
!123 = !DILocation(line: 27, column: 2, scope: !85)
!124 = distinct !DISubprogram(name: "toy_rsa_private", scope: !15, file: !15, line: 5, type: !125, scopeLine: 6, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !14, retainedNodes: !2)
!125 = !DISubroutineType(types: !126)
!126 = !{!6, !24, !127}
!127 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !128, size: 64)
!128 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !129)
!129 = !DIDerivedType(tag: DW_TAG_typedef, name: "toy_key", file: !29, line: 14, baseType: !130)
!130 = distinct !DICompositeType(tag: DW_TAG_structure_type, file: !29, line: 9, size: 192, elements: !131)
!131 = !{!132, !133, !134, !135}
!132 = !DIDerivedType(tag: DW_TAG_member, name: "plen", scope: !130, file: !29, line: 10, baseType: !33, size: 64)
!133 = !DIDerivedType(tag: DW_TAG_member, name: "p", scope: !130, file: !29, line: 11, baseType: !36, size: 32, offset: 64)
!134 = !DIDerivedType(tag: DW_TAG_member, name: "n", scope: !130, file: !29, line: 12, baseType: !6, size: 32, offset: 96)
!135 = !DIDerivedType(tag: DW_TAG_member, name: "d", scope: !130, file: !29, line: 13, baseType: !6, size: 32, offset: 128)
!136 = !DILocalVariable(name: "x", arg: 1, scope: !124, file: !15, line: 5, type: !24)
!137 = !DILocation(line: 0, scope: !124)
!138 = !DILocalVariable(name: "sk", arg: 2, scope: !124, file: !15, line: 5, type: !127)
!139 = !DILocation(line: 12, column: 2, scope: !140)
!140 = distinct !DILexicalBlock(scope: !141, file: !15, line: 12, column: 2)
!141 = distinct !DILexicalBlock(scope: !124, file: !15, line: 12, column: 2)
!142 = !DILocation(line: 12, column: 2, scope: !141)
!143 = !DILocation(line: 15, column: 6, scope: !144)
!144 = distinct !DILexicalBlock(scope: !124, file: !15, line: 15, column: 6)
!145 = !DILocation(line: 15, column: 11, scope: !144)
!146 = !DILocation(line: 15, column: 6, scope: !124)
!147 = !DILocation(line: 16, column: 3, scope: !144)
!148 = !DILocation(line: 19, column: 13, scope: !124)
!149 = !DILocalVariable(name: "plen", scope: !124, file: !15, line: 8, type: !33)
!150 = !DILocation(line: 20, column: 11, scope: !151)
!151 = distinct !DILexicalBlock(scope: !124, file: !15, line: 20, column: 6)
!152 = !DILocation(line: 20, column: 6, scope: !124)
!153 = !DILocation(line: 21, column: 3, scope: !151)
!154 = !DILocation(line: 24, column: 10, scope: !124)
!155 = !DILocation(line: 24, column: 6, scope: !124)
!156 = !DILocalVariable(name: "p", scope: !124, file: !15, line: 7, type: !157)
!157 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !158, size: 64)
!158 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !25)
!159 = !DILocation(line: 25, column: 2, scope: !124)
!160 = !DILocation(line: 25, column: 14, scope: !124)
!161 = !DILocation(line: 25, column: 18, scope: !124)
!162 = !DILocation(line: 25, column: 21, scope: !124)
!163 = !DILocation(line: 25, column: 24, scope: !124)
!164 = !DILocation(line: 26, column: 5, scope: !165)
!165 = distinct !DILexicalBlock(scope: !124, file: !15, line: 25, column: 30)
!166 = !DILocation(line: 27, column: 8, scope: !165)
!167 = distinct !{!167, !159, !168, !122}
!168 = !DILocation(line: 28, column: 2, scope: !124)
!169 = !DILocation(line: 31, column: 10, scope: !124)
!170 = !DILocalVariable(name: "d", scope: !124, file: !15, line: 9, type: !6)
!171 = !DILocation(line: 32, column: 17, scope: !124)
!172 = !DILocation(line: 32, column: 7, scope: !124)
!173 = !DILocation(line: 32, column: 22, scope: !124)
!174 = !DILocation(line: 32, column: 30, scope: !124)
!175 = !DILocation(line: 32, column: 28, scope: !124)
!176 = !DILocalVariable(name: "c", scope: !124, file: !15, line: 9, type: !6)
!177 = !DILocation(line: 33, column: 27, scope: !124)
!178 = !DILocation(line: 33, column: 6, scope: !124)
!179 = !DILocalVariable(name: "m", scope: !124, file: !15, line: 9, type: !6)
!180 = !DILocation(line: 36, column: 12, scope: !124)
!181 = !DILocalVariable(name: "blind", scope: !124, file: !15, line: 9, type: !6)
!182 = !DILocation(line: 37, column: 13, scope: !124)
!183 = !DILocation(line: 37, column: 11, scope: !124)
!184 = !DILocation(line: 37, column: 2, scope: !124)
!185 = !DILocation(line: 38, column: 1, scope: !124)
