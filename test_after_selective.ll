; ModuleID = 'test.ll'
source_filename = "test.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@.str = private unnamed_addr constant [17 x i8] c"Tests completed\0A\00", align 1

; Function Attrs: noinline nounwind uwtable
define dso_local void @small_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2) #0 {
  br label %4

4:                                                ; preds = %12, %3
  %indvars.iv = phi i64 [ %indvars.iv.next, %12 ], [ 0, %3 ]
  %exitcond = icmp ne i64 %indvars.iv, 8
  br i1 %exitcond, label %5, label %13

5:                                                ; preds = %4
  %6 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %7 = load i32, ptr %6, align 4
  %8 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %9 = load i32, ptr %8, align 4
  %10 = add nsw i32 %7, %9
  %11 = getelementptr inbounds i32, ptr %2, i64 %indvars.iv
  store i32 %10, ptr %11, align 4
  br label %12

12:                                               ; preds = %5
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %4, !llvm.loop !6

13:                                               ; preds = %4
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @large_loop_unit_stride(ptr noundef %0, ptr noundef %1, ptr noundef %2, i32 noundef %3) #0 {
  %smax = call i32 @llvm.smax.i32(i32 %3, i32 0)
  %wide.trip.count = zext i32 %smax to i64
  br label %5

5:                                                ; preds = %13, %4
  %indvars.iv = phi i64 [ %indvars.iv.next, %13 ], [ 0, %4 ]
  %exitcond = icmp ne i64 %indvars.iv, %wide.trip.count
  br i1 %exitcond, label %6, label %14

6:                                                ; preds = %5
  %7 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %8 = load i32, ptr %7, align 4
  %9 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %10 = load i32, ptr %9, align 4
  %11 = add nsw i32 %8, %10
  %12 = getelementptr inbounds i32, ptr %2, i64 %indvars.iv
  store i32 %11, ptr %12, align 4
  br label %13

13:                                               ; preds = %6
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %5, !llvm.loop !9

14:                                               ; preds = %5
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @irregular_stride_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %smax = call i32 @llvm.smax.i32(i32 %2, i32 0)
  %wide.trip.count = zext i32 %smax to i64
  br label %4

4:                                                ; preds = %11, %3
  %indvars.iv = phi i64 [ %indvars.iv.next, %11 ], [ 0, %3 ]
  %exitcond = icmp ne i64 %indvars.iv, %wide.trip.count
  br i1 %exitcond, label %5, label %12

5:                                                ; preds = %4
  %6 = mul nuw nsw i64 %indvars.iv, 7
  %7 = add nuw nsw i64 %6, 3
  %8 = getelementptr inbounds i32, ptr %0, i64 %7
  %9 = load i32, ptr %8, align 4
  %10 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  store i32 %9, ptr %10, align 4
  br label %11

11:                                               ; preds = %5
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %4, !llvm.loop !11

12:                                               ; preds = %4
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @nested_loops(ptr noundef %0, ptr noundef %1, ptr noundef %2, i32 noundef %3, i32 noundef %4) #0 {
  %smax = call i32 @llvm.smax.i32(i32 %4, i32 0)
  %smax6 = call i32 @llvm.smax.i32(i32 %3, i32 0)
  %wide.trip.count7 = zext i32 %smax6 to i64
  br label %6

6:                                                ; preds = %24, %5
  %indvars.iv3 = phi i64 [ %indvars.iv.next4, %24 ], [ 0, %5 ]
  %exitcond8 = icmp ne i64 %indvars.iv3, %wide.trip.count7
  br i1 %exitcond8, label %7, label %25

7:                                                ; preds = %6
  %wide.trip.count = zext i32 %smax to i64
  br label %8

8:                                                ; preds = %22, %7
  %indvars.iv = phi i64 [ %indvars.iv.next, %22 ], [ 0, %7 ]
  %exitcond = icmp ne i64 %indvars.iv, %wide.trip.count
  br i1 %exitcond, label %9, label %23

9:                                                ; preds = %8
  %10 = getelementptr inbounds ptr, ptr %0, i64 %indvars.iv3
  %11 = load ptr, ptr %10, align 8
  %12 = getelementptr inbounds i32, ptr %11, i64 %indvars.iv
  %13 = load i32, ptr %12, align 4
  %14 = getelementptr inbounds ptr, ptr %1, i64 %indvars.iv3
  %15 = load ptr, ptr %14, align 8
  %16 = getelementptr inbounds i32, ptr %15, i64 %indvars.iv
  %17 = load i32, ptr %16, align 4
  %18 = mul nsw i32 %13, %17
  %19 = getelementptr inbounds ptr, ptr %2, i64 %indvars.iv3
  %20 = load ptr, ptr %19, align 8
  %21 = getelementptr inbounds i32, ptr %20, i64 %indvars.iv
  store i32 %18, ptr %21, align 4
  br label %22

22:                                               ; preds = %9
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %8, !llvm.loop !12

23:                                               ; preds = %8
  br label %24

24:                                               ; preds = %23
  %indvars.iv.next4 = add nuw nsw i64 %indvars.iv3, 1
  br label %6, !llvm.loop !13

25:                                               ; preds = %6
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @memory_heavy_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2, ptr noundef %3, ptr noundef %4, ptr noundef %5, ptr noundef %6, ptr noundef %7, ptr noundef %8, i32 noundef %9) #0 {
  %smax = call i32 @llvm.smax.i32(i32 %9, i32 0)
  %wide.trip.count = zext i32 %smax to i64
  br label %11

11:                                               ; preds = %37, %10
  %indvars.iv = phi i64 [ %indvars.iv.next, %37 ], [ 0, %10 ]
  %exitcond = icmp ne i64 %indvars.iv, %wide.trip.count
  br i1 %exitcond, label %12, label %38

12:                                               ; preds = %11
  %13 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %14 = load i32, ptr %13, align 4
  %15 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %16 = load i32, ptr %15, align 4
  %17 = add nsw i32 %14, %16
  %18 = getelementptr inbounds i32, ptr %2, i64 %indvars.iv
  %19 = load i32, ptr %18, align 4
  %20 = add nsw i32 %17, %19
  %21 = getelementptr inbounds i32, ptr %3, i64 %indvars.iv
  %22 = load i32, ptr %21, align 4
  %23 = add nsw i32 %20, %22
  %24 = getelementptr inbounds i32, ptr %4, i64 %indvars.iv
  %25 = load i32, ptr %24, align 4
  %26 = add nsw i32 %23, %25
  %27 = getelementptr inbounds i32, ptr %5, i64 %indvars.iv
  %28 = load i32, ptr %27, align 4
  %29 = add nsw i32 %26, %28
  %30 = getelementptr inbounds i32, ptr %6, i64 %indvars.iv
  %31 = load i32, ptr %30, align 4
  %32 = add nsw i32 %29, %31
  %33 = getelementptr inbounds i32, ptr %7, i64 %indvars.iv
  %34 = load i32, ptr %33, align 4
  %35 = add nsw i32 %32, %34
  %36 = getelementptr inbounds i32, ptr %8, i64 %indvars.iv
  store i32 %35, ptr %36, align 4
  br label %37

37:                                               ; preds = %12
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %11, !llvm.loop !14

38:                                               ; preds = %11
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @compute_intensive_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %smax = call i32 @llvm.smax.i32(i32 %2, i32 0)
  %wide.trip.count = zext i32 %smax to i64
  br label %4

4:                                                ; preds = %15, %3
  %indvars.iv = phi i64 [ %indvars.iv.next, %15 ], [ 0, %3 ]
  %exitcond = icmp ne i64 %indvars.iv, %wide.trip.count
  br i1 %exitcond, label %5, label %16

5:                                                ; preds = %4
  %6 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %7 = load float, ptr %6, align 4
  %8 = fmul float %7, %7
  %9 = call float @llvm.fmuladd.f32(float 2.000000e+00, float %8, float %8)
  %10 = fmul float 5.000000e-01, %9
  %11 = fneg float %10
  %12 = call float @llvm.fmuladd.f32(float %11, float %9, float %9)
  %13 = fadd float %12, 3.000000e+00
  %14 = getelementptr inbounds float, ptr %1, i64 %indvars.iv
  store float %13, ptr %14, align 4
  br label %15

15:                                               ; preds = %5
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %4, !llvm.loop !15

16:                                               ; preds = %4
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare float @llvm.fmuladd.f32(float, float, float) #1

; Function Attrs: noinline nounwind uwtable
define dso_local void @aliasing_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %smax = call i32 @llvm.smax.i32(i32 %2, i32 0)
  %wide.trip.count = zext i32 %smax to i64
  br label %4

4:                                                ; preds = %12, %3
  %indvars.iv = phi i64 [ %indvars.iv.next, %12 ], [ 0, %3 ]
  %exitcond = icmp ne i64 %indvars.iv, %wide.trip.count
  br i1 %exitcond, label %5, label %13

5:                                                ; preds = %4
  %6 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %7 = load i32, ptr %6, align 4
  %8 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %9 = load i32, ptr %8, align 4
  %10 = add nsw i32 %7, %9
  %11 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  store i32 %10, ptr %11, align 4
  br label %12

12:                                               ; preds = %5
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %4, !llvm.loop !16

13:                                               ; preds = %4
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @fixed_large_trip(ptr noundef %0, ptr noundef %1, ptr noundef %2) #0 {
  br label %4

4:                                                ; preds = %14, %3
  %indvars.iv = phi i64 [ %indvars.iv.next, %14 ], [ 0, %3 ]
  %exitcond = icmp ne i64 %indvars.iv, 1024
  br i1 %exitcond, label %5, label %15

5:                                                ; preds = %4
  %6 = getelementptr inbounds double, ptr %0, i64 %indvars.iv
  %7 = load double, ptr %6, align 8
  %8 = getelementptr inbounds double, ptr %1, i64 %indvars.iv
  %9 = load double, ptr %8, align 8
  %10 = getelementptr inbounds double, ptr %0, i64 %indvars.iv
  %11 = load double, ptr %10, align 8
  %12 = call double @llvm.fmuladd.f64(double %7, double %9, double %11)
  %13 = getelementptr inbounds double, ptr %2, i64 %indvars.iv
  store double %12, ptr %13, align 8
  br label %14

14:                                               ; preds = %5
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %4, !llvm.loop !17

15:                                               ; preds = %4
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fmuladd.f64(double, double, double) #1

; Function Attrs: noinline nounwind uwtable
define dso_local void @balanced_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2, i32 noundef %3) #0 {
  %smax = call i32 @llvm.smax.i32(i32 %3, i32 0)
  %wide.trip.count = zext i32 %smax to i64
  br label %5

5:                                                ; preds = %17, %4
  %indvars.iv = phi i64 [ %indvars.iv.next, %17 ], [ 0, %4 ]
  %exitcond = icmp ne i64 %indvars.iv, %wide.trip.count
  br i1 %exitcond, label %6, label %18

6:                                                ; preds = %5
  %7 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %8 = load float, ptr %7, align 4
  %9 = getelementptr inbounds float, ptr %1, i64 %indvars.iv
  %10 = load float, ptr %9, align 4
  %11 = fmul float %8, %10
  %12 = fmul float %11, %11
  %13 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %14 = load float, ptr %13, align 4
  %15 = fadd float %12, %14
  %16 = getelementptr inbounds float, ptr %2, i64 %indvars.iv
  store float %15, ptr %16, align 4
  br label %17

17:                                               ; preds = %6
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %5, !llvm.loop !18

18:                                               ; preds = %5
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @tiny_loop(ptr noundef %0) #0 {
  br label %2

2:                                                ; preds = %8, %1
  %indvars.iv = phi i64 [ %indvars.iv.next, %8 ], [ 0, %1 ]
  %exitcond = icmp ne i64 %indvars.iv, 4
  br i1 %exitcond, label %3, label %9

3:                                                ; preds = %2
  %4 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %5 = load i32, ptr %4, align 4
  %6 = mul nsw i32 %5, 2
  %7 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  store i32 %6, ptr %7, align 4
  br label %8

8:                                                ; preds = %3
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %2, !llvm.loop !19

9:                                                ; preds = %2
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @main() #0 {
  %1 = sext i32 1000 to i64
  %2 = mul i64 %1, 4
  %3 = call noalias ptr @malloc(i64 noundef %2) #5
  %4 = sext i32 1000 to i64
  %5 = mul i64 %4, 4
  %6 = call noalias ptr @malloc(i64 noundef %5) #5
  %7 = sext i32 1000 to i64
  %8 = mul i64 %7, 4
  %9 = call noalias ptr @malloc(i64 noundef %8) #5
  br label %10

10:                                               ; preds = %17, %0
  %indvars.iv = phi i64 [ %indvars.iv.next, %17 ], [ 0, %0 ]
  %exitcond = icmp ne i64 %indvars.iv, 1000
  br i1 %exitcond, label %11, label %18

11:                                               ; preds = %10
  %12 = getelementptr inbounds i32, ptr %3, i64 %indvars.iv
  %13 = trunc nuw nsw i64 %indvars.iv to i32
  store i32 %13, ptr %12, align 4
  %14 = mul nuw nsw i64 %indvars.iv, 2
  %15 = getelementptr inbounds i32, ptr %6, i64 %indvars.iv
  %16 = trunc nuw nsw i64 %14 to i32
  store i32 %16, ptr %15, align 4
  br label %17

17:                                               ; preds = %11
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  br label %10, !llvm.loop !20

18:                                               ; preds = %10
  call void @small_loop(ptr noundef %3, ptr noundef %6, ptr noundef %9)
  call void @large_loop_unit_stride(ptr noundef %3, ptr noundef %6, ptr noundef %9, i32 noundef 1000)
  %19 = sext i32 1000 to i64
  %20 = mul i64 %19, 4
  %21 = call noalias ptr @malloc(i64 noundef %20) #5
  %22 = sext i32 1000 to i64
  %23 = mul i64 %22, 4
  %24 = call noalias ptr @malloc(i64 noundef %23) #5
  br label %25

25:                                               ; preds = %30, %18
  %indvars.iv3 = phi i64 [ %indvars.iv.next4, %30 ], [ 0, %18 ]
  %exitcond6 = icmp ne i64 %indvars.iv3, 1000
  br i1 %exitcond6, label %26, label %31

26:                                               ; preds = %25
  %27 = trunc nuw nsw i64 %indvars.iv3 to i32
  %28 = sitofp i32 %27 to float
  %29 = getelementptr inbounds float, ptr %21, i64 %indvars.iv3
  store float %28, ptr %29, align 4
  br label %30

30:                                               ; preds = %26
  %indvars.iv.next4 = add nuw nsw i64 %indvars.iv3, 1
  br label %25, !llvm.loop !21

31:                                               ; preds = %25
  call void @compute_intensive_loop(ptr noundef %21, ptr noundef %24, i32 noundef 1000)
  %32 = call i32 (ptr, ...) @printf(ptr noundef @.str)
  call void @free(ptr noundef %3) #6
  call void @free(ptr noundef %6) #6
  call void @free(ptr noundef %9) #6
  call void @free(ptr noundef %21) #6
  call void @free(ptr noundef %24) #6
  ret i32 0
}

; Function Attrs: nounwind allocsize(0)
declare noalias ptr @malloc(i64 noundef) #2

declare i32 @printf(ptr noundef, ...) #3

; Function Attrs: nounwind
declare void @free(ptr noundef) #4

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i32 @llvm.smax.i32(i32, i32) #1

attributes #0 = { noinline nounwind uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #2 = { nounwind allocsize(0) "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind allocsize(0) }
attributes #6 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"clang version 20.1.8 (https://github.com/llvm/llvm-project.git 87f0227cb60147a26a1eeb4fb06e3b505e9c7261)"}
!6 = distinct !{!6, !7, !8}
!7 = !{!"llvm.loop.vectorize.enable", i1 false}
!8 = !{!"llvm.loop.mustprogress"}
!9 = distinct !{!9, !10, !8}
!10 = !{!"llvm.loop.vectorize.enable", i1 true}
!11 = distinct !{!11, !10, !8}
!12 = distinct !{!12, !7, !8}
!13 = distinct !{!13, !8}
!14 = distinct !{!14, !10, !8}
!15 = distinct !{!15, !10, !8}
!16 = distinct !{!16, !10, !8}
!17 = distinct !{!17, !10, !8}
!18 = distinct !{!18, !10, !8}
!19 = distinct !{!19, !7, !8}
!20 = distinct !{!20, !10, !8}
!21 = distinct !{!21, !10, !8}
